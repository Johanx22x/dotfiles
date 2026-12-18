pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.components
import qs.modules
import qs.modules.desktop
import qs.modules.dock
import qs.modules.lock
import qs.themes.mac
import "../components"

// The dock: an island at the bottom that keeps its own room.
//
// THE MAGNIFICATION IS ONE MAP OF THE WHOLE DOCK and not a size per icon. edge()
// is the integral of the scale curve around the pointer, and both edges of every
// icon go through it, so the icon under the pointer stays under it and the rest
// are pushed out by exactly what it grew. Sizes worked out one by one and laid
// in a row slide away from the pointer as they change.
//
// THE WINDOW HAS ONE SIZE, tall enough for an icon at full zoom with its label
// and a menu over it, and the mask follows what is drawn.
PanelWindow {
    id: root

    required property var modelData

    readonly property string screenName: root.modelData?.name ?? ""
    readonly property real screenWidth: root.modelData?.width ?? 0

    // ---------------- Metrics --------------------------------------------

    readonly property int count: slots.count
    readonly property real size: Math.min(Mac.dockSize, (root.screenWidth - 50) / Math.max(1, root.count) / 1.18)
    readonly property real cell: root.size * 1.18
    readonly property real plateHeight: root.size + 26
    readonly property real baseline: root.height - 24
    readonly property int dividerWidth: 14

    // ---------------- Pointer --------------------------------------------

    property real pointerX: 0
    property bool inside: false
    property real zoom: root.inside && !root.dragged && !menu.visible ? 1 : 0
    readonly property real growth: (Mac.dockZoom - 1) * root.zoom
    readonly property real reach: root.size * 3

    Behavior on zoom { NumberAnimation { duration: 190; easing.type: Easing.OutQuad } }

    function edge(x: real): real {
        const q = x - root.pointerX;
        const c = Math.max(-root.reach, Math.min(root.reach, q));
        return root.pointerX + q + root.growth / 2 * (c + root.reach / Math.PI * Math.sin(Math.PI * c / root.reach));
    }

    // ---------------- What is in it --------------------------------------

    property var dragged: null
    property real dragX: 0
    property real dragY: 0
    readonly property bool dragOut: root.dragged !== null && root.dragY < root.baseline - root.size - 100

    // The order on screen: the store's, with the dragged icon where the pointer
    // has taken it.
    readonly property var order: {
        const ids = DockState.items.map(item => item.id);
        const held = root.dragged?.modelData;
        if (!held?.pinned || root.dragOut)
            return ids;
        const pinned = DockState.items.filter(item => item.pinned).map(item => item.id);
        const rest = ids.filter(id => !pinned.includes(id));
        const others = pinned.filter(id => id !== held.id);
        const at = Math.max(0, Math.min(others.length, Math.round((root.dragX - root.start) / root.cell - 0.5)));
        others.splice(at, 0, held.id);
        return [...others, ...rest];
    }
    readonly property int pinnedCount: DockState.items.filter(item => item.pinned).length
    readonly property bool divided: root.pinnedCount > 0 && root.pinnedCount < root.count

    readonly property real total: root.count * root.cell + (root.divided ? root.dividerWidth : 0)
    readonly property real start: (root.width - root.total) / 2

    function slotX(id: string): real {
        const at = root.order.indexOf(id);
        return root.start + at * root.cell + (root.divided && at >= root.pinnedCount ? root.dividerWidth : 0);
    }

    readonly property real plateLeft: root.edge(root.start) - 8
    readonly property real plateRight: root.edge(root.start + root.total) + 8

    // ---------------- Hiding ---------------------------------------------

    readonly property bool hidden: DesktopWidgets.editing
        || Mac.dockHides && !root.inside && !menu.visible && !root.dragged && !edgeHover.hovered

    // ---------------- The window -----------------------------------------

    screen: modelData
    color: "transparent"
    visible: root.count > 0 && !LockState.locked
    implicitHeight: Math.max(root.size * 2.2 + 70, 330)
    exclusiveZone: Mac.dockHides ? 0 : Mac.dockRoom
    exclusionMode: ExclusionMode.Normal

    WlrLayershell.namespace: "quickshell-dock"
    // The panes in this window that want the compositor's blur: modules/BlurRegions.qml.
    BackgroundEffect.blurRegion: Region { regions: BlurRegions.of(root, BlurRegions.revision) }
    WlrLayershell.layer: WlrLayer.Top

    anchors {
        bottom: true
        left: true
        right: true
    }

    mask: Region {
        item: root.hidden ? bottomEdge : menu.visible || root.dragged ? everything : reachable

        Region {
            item: menu.visible ? null : bottomEdge
        }
    }

    Item {
        id: everything

        anchors.fill: parent
    }

    Item {
        id: reachable

        x: root.plateLeft
        width: root.plateRight - root.plateLeft
        height: root.plateHeight + 8 + root.size * root.growth
        y: parent.height - height
    }

    Item {
        id: bottomEdge

        y: parent.height - height
        width: parent.width
        height: Mac.dockHides ? 3 : 0

        HoverHandler { id: edgeHover }
    }

    HoverHandler {
        id: hover

        onPointChanged: root.follow()
        onHoveredChanged: root.follow()
    }

    function follow(): void {
        const at = hover.point.position;
        root.inside = hover.hovered && !root.hidden && at.x > root.plateLeft && at.x < root.plateRight
            && at.y > root.baseline - root.size * (1 + root.growth) - 14;
        if (root.inside)
            root.pointerX = at.x;
    }

    MouseArea {
        anchors.fill: parent
        enabled: menu.visible
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onPressed: menu.close()
    }

    Item {
        id: island

        width: parent.width
        height: parent.height
        y: root.hidden ? root.plateHeight + 60 : 0

        Behavior on y {
            NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: [0.3, 1, 0.4, 1, 1, 1] }
        }

        Glass {
            id: plate

            x: root.plateLeft
            width: root.plateRight - root.plateLeft
            y: parent.height - 8 - root.plateHeight
            height: root.plateHeight
            radius: root.size * 0.24 + 11
            screen: root.modelData
            screenX: plate.x
            screenY: (root.modelData?.height ?? 0) - root.height + plate.y
            density: 0.5
        }

        // The line between what stays and what is only open. It is the handle
        // for the size of the dock too.
        Item {
            x: root.edge(root.start + root.pinnedCount * root.cell + root.dividerWidth / 2) - width / 2
            y: plate.y
            width: root.dividerWidth
            height: plate.height
            visible: root.divided

            Rectangle {
                anchors.centerIn: parent
                width: 1
                height: parent.height - 20
                color: Qt.rgba(1, 1, 1, 0.25)
            }
            MouseArea {
                property real from: 0
                property int was: 0

                anchors.fill: parent
                cursorShape: Qt.SizeVerCursor
                preventStealing: true
                onPressed: mouse => {
                    from = mapToItem(null, 0, mouse.y).y;
                    was = Mac.dockSize;
                }
                onPositionChanged: mouse => Themes.setOption("dockSize",
                    Math.max(34, Math.min(84, Math.round(was + from - mapToItem(null, 0, mouse.y).y))))
            }
        }

        Repeater {
            id: slots

            model: ScriptModel {
                values: DockState.items
                objectProp: "id"
            }

            DockIcon {
                dock: root
            }
        }

        // The name of the app under the pointer.
        Rectangle {
            id: tip

            property var over: null

            readonly property string text: root.dragged ? (root.dragOut && root.dragged.modelData.pinned ? "Remove" : "")
                : tip.over?.modelData.name ?? ""

            x: (tip.over?.centre ?? 0) - width / 2
            y: (tip.over?.headY ?? 0) - 42
            width: name.implicitWidth + 24
            height: 30
            radius: 9
            color: Theme.surfaceContainer
            border.width: 1
            border.color: Mac.edge
            visible: opacity > 0
            opacity: tip.text !== "" && !menu.visible && (root.inside || root.dragged) ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: 120 } }

            Label {
                id: name

                anchors.centerIn: parent
                text: tip.text
                size: 13.5
            }
        }
    }

    function hovered(icon: var): void {
        tip.over = icon;
    }

    function remove(icon: var): void {
        poof.x = root.dragX - poof.width / 2;
        poof.y = root.dragY - poof.height / 2;
        puff.restart();
        DockState.unpin(icon.modelData.id);
    }

    // What is left of an icon taken out of the dock.
    Rectangle {
        id: poof

        width: 60
        height: 60
        radius: 30
        color: Qt.rgba(1, 1, 1, 0.6)
        opacity: 0

        ParallelAnimation {
            id: puff

            NumberAnimation { target: poof; property: "opacity"; from: 0.7; to: 0; duration: 350; easing.type: Easing.OutCubic }
            NumberAnimation { target: poof; property: "scale"; from: 0.6; to: 1.8; duration: 350; easing.type: Easing.OutCubic }
        }
    }

    function openMenu(icon: var): void {
        Surfaces.dismiss();
        menu.app = icon.modelData;
        menu.centre = icon.centre;
        menu.visible = true;
    }

    // True when there was one to close: that click is spent on it.
    function closeMenu(): bool {
        const open = menu.visible;
        menu.close();
        return open;
    }

    Connections {
        target: Surfaces

        function onDismissPopouts(): void {
            menu.close();
        }
    }

    FocusGrab {
        window: root
        targetScreen: root.modelData
        active: menu.visible
        // The catcher is mapped over the dock and took the clicks meant for the
        // menu. Inside this window the dock closes the menu by itself.
        passthrough: Qt.rect(0, (root.modelData?.height ?? 0) - root.height, root.screenWidth, root.height)
        onDismissed: menu.close()
    }

    Glass {
        id: menu

        property var app: null
        property real centre: 0

        function close(): void {
            menu.visible = false;
        }

        visible: false
        width: entries.implicitWidth
        height: entries.implicitHeight
        x: Math.max(8, Math.min(root.width - width - 8, menu.centre - width / 2))
        y: root.baseline - root.size - 18 - height
        radius: 12
        screen: root.modelData
        screenX: menu.x
        screenY: (root.modelData?.height ?? 0) - root.height + menu.y

        MenuList {
            id: entries

            onChosen: menu.close()
            entries: {
                const app = menu.app;
                if (!app)
                    return [];
                const id = app.id;
                const windows = app.running ? DockState.toplevels(id) : [];
                return [
                    ...windows.map(window => ({ text: window.title || app.name, run: () => window.activate() })),
                    ...(windows.length > 0 ? [{}] : []),
                    { text: app.running ? "New window" : "Open", run: () => DockState.launch(id) },
                    {},
                    app.pinned ? { text: "Remove from Dock", run: () => DockState.unpin(id) }
                        : { text: "Keep in Dock", run: () => DockState.pin(id) },
                    ...(app.running ? [{ text: "Quit", run: () => DockState.quit(id) }] : [])
                ];
            }
        }
    }
}
