pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.modules
import qs.modules.desktop
import qs.modules.lock
import qs.modules.settings
import qs.modules.wallpaper
import qs.themes.mac
import "../components"

// The desktop: the widgets of this monitor, behind every window. Editing brings
// the same surface to the front, so a widget is dragged where it really is.
PanelWindow {
    id: root

    required property var modelData

    readonly property string key: Config.screenKey(root.modelData)
    readonly property bool editing: DesktopWidgets.editing
    readonly property bool portrait: root.height > root.width
    readonly property bool hasBar: Screens.hasBar(root.modelData)

    // ---------------- The grid -------------------------------------------
    //
    // 128 px is 35 mm on a 27 inch monitor at 2560 by 1440, which is what a
    // small widget measures on a Mac. It is an option because not every monitor
    // is that one.

    readonly property int cell: Mac.widgetSize
    readonly property int gutter: Math.round(root.cell * 0.11)
    readonly property int pitch: root.cell + root.gutter
    readonly property int top: (root.hasBar ? Theme.barHeight : 0) + 20
    readonly property int bottom: root.hasBar && !Mac.dockHides ? Mac.dockRoom + 12 : 20
    readonly property int columns: Math.max(2, Math.floor((root.width - 40 + root.gutter) / root.pitch))
    readonly property int rows: Math.max(1, Math.floor((root.height - root.top - root.bottom + root.gutter) / root.pitch))
    // A portrait monitor is too narrow for a margin on one side to look meant.
    readonly property int left: root.portrait
        ? Math.round((root.width - (root.columns * root.pitch - root.gutter)) / 2) : 20

    function span(cells: int): int {
        return cells * root.pitch - root.gutter;
    }

    readonly property var layout: DesktopWidgets.layoutOf(root.key)
    readonly property var places: DesktopWidgets.place(root.layout, root.columns, root.rows)

    // Nothing is drawn, read or animated under a window that covers everything.
    readonly property bool seen: !Compositor.hasFullscreenOn(root.modelData?.name ?? "") && !LockState.locked

    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "quickshell-desktop"
    WlrLayershell.layer: root.editing ? WlrLayer.Top : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: root.editing ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    // ---------------- The wallpaper under it ------------------------------

    Rectangle {
        anchors.fill: parent
        color: Qt.rgba(0, 0, 0, 0.35)
        opacity: root.editing ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (root.editing || menu.visible) {
                menu.visible = false;
                return;
            }
            Surfaces.dismiss();
            if (mouse.button !== Qt.RightButton)
                return;
            menu.x = Math.min(mouse.x, root.width - menu.width - 8);
            menu.y = Math.min(mouse.y, root.height - menu.height - 8);
            menu.visible = true;
        }
    }

    // ---------------- The widgets ----------------------------------------

    Item {
        id: board

        anchors.fill: parent
        visible: root.seen
        focus: root.editing
        Keys.onEscapePressed: DesktopWidgets.done()

        Dashes {
            id: shadowSlot

            property int column: 0
            property int row: 0
            property string size: "S"

            visible: false
            x: root.left + shadowSlot.column * root.pitch
            y: root.top + shadowSlot.row * root.pitch
            width: root.span(DesktopWidgets.sizes[shadowSlot.size][0])
            height: root.span(DesktopWidgets.sizes[shadowSlot.size][1])
            radius: root.cell * 0.17
            weight: 2
        }

        Repeater {
            model: root.layout.length

            WidgetFrame {
                id: frame

                required property int index
                readonly property var place: root.places[frame.index] ?? null

                desktop: root
                ghost: shadowSlot
                widget: root.layout[frame.index] ?? null
                number: frame.index
                visible: frame.place !== null
                slotX: root.left + (frame.place?.column ?? 0) * root.pitch
                slotY: root.top + (frame.place?.row ?? 0) * root.pitch
                width: root.span(DesktopWidgets.sizes[frame.place?.size ?? "S"][0])
                height: root.span(DesktopWidgets.sizes[frame.place?.size ?? "S"][1])
            }
        }
    }

    // ---------------- The menu of the desktop ------------------------------

    Glass {
        id: menu

        visible: false
        width: entries.implicitWidth
        height: entries.implicitHeight
        radius: 12
        screen: root.modelData
        screenX: menu.x
        screenY: menu.y

        MenuList {
            id: entries

            onChosen: menu.visible = false
            entries: [
                { text: "Edit widgets", run: () => DesktopWidgets.edit() },
                { text: "Change wallpaper", run: () => WallpaperState.open() },
                {},
                { text: "Desktop and dock settings", run: () => SettingsState.openPage("appearance") }
            ]
        }
    }

    // ---------------- The gallery ----------------------------------------

    Loader {
        active: root.editing
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 12
        sourceComponent: Gallery {
            desktop: root
        }
    }
}
