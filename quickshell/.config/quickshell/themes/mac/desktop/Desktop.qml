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

    //
    // IT REACHES EVERY EDGE. A cell of exactly the size asked for leaves what does
    // not divide as a strip on the right and another at the bottom, up to a whole
    // cell wide. So the cell gives way a little until a whole number of them fills
    // the width, and what is left of the height goes between the rows. Of the two
    // column counts around the size asked for, the one that bends less wins.

    readonly property int left: 20
    readonly property int top: (root.hasBar ? Theme.barHeight : 0) + 20
    readonly property int bottom: root.hasBar && !Mac.dockHides ? Mac.dockRoom + 12 : 20

    readonly property var grid: {
        const gap = 0.11;
        const wide = root.width - root.left * 2;
        const tall = root.height - root.top - root.bottom;
        const asked = Mac.widgetSize;
        const fitting = columns => {
            const cell = wide / (columns * (1 + gap) - gap);
            const gutter = cell * gap;
            const rows = Math.max(1, Math.floor((tall + gutter) / (cell + gutter)));
            const spare = rows > 1 ? Math.max(0, tall - rows * (cell + gutter) + gutter) / (rows - 1) : 0;
            return { columns: columns, rows: rows, cell: cell, gutter: gutter, spare: spare,
                bend: (Math.abs(cell - asked) + spare) / asked };
        };
        const fewest = Math.max(2, Math.floor((wide / asked + gap) / (1 + gap)));
        const fewer = fitting(fewest);
        const more = fitting(fewest + 1);
        return more.bend < fewer.bend ? more : fewer;
    }
    readonly property int columns: root.grid.columns
    readonly property int rows: root.grid.rows
    readonly property real cell: root.grid.cell
    readonly property real pitchX: root.grid.cell + root.grid.gutter
    readonly property real pitchY: root.pitchX + root.grid.spare

    // Rounded at the edges and not at the size, so the last column ends on the
    // margin and not a few pixels away from it.
    function columnX(column: int): int {
        return Math.round(root.left + column * root.pitchX);
    }

    function rowY(row: int): int {
        return Math.round(root.top + row * root.pitchY);
    }

    function spanX(column: int, cells: int): int {
        return Math.round(root.left + (column + cells) * root.pitchX - root.grid.gutter) - root.columnX(column);
    }

    function spanY(row: int, cells: int): int {
        return Math.round(root.top + (row + cells) * root.pitchY - root.grid.gutter - root.grid.spare) - root.rowY(row);
    }

    readonly property var layout: DesktopWidgets.layoutOf(root.key)
    readonly property var places: DesktopWidgets.place(root.layout, root.columns, root.rows)

    // Nothing is drawn, read or animated under a window that covers everything.
    readonly property bool seen: !Compositor.hasFullscreenOn(root.modelData?.name ?? "") && !LockState.locked

    screen: modelData
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.namespace: "quickshell-desktop"
    // The panes in this window that want the compositor's blur: modules/BlurRegions.qml.
    BackgroundEffect.blurRegion: Region { regions: BlurRegions.of(root, BlurRegions.revision) }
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
            x: root.columnX(shadowSlot.column)
            y: root.rowY(shadowSlot.row)
            width: root.spanX(shadowSlot.column, DesktopWidgets.sizes[shadowSlot.size][0])
            height: root.spanY(shadowSlot.row, DesktopWidgets.sizes[shadowSlot.size][1])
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
                slotX: root.columnX(frame.place?.column ?? 0)
                slotY: root.rowY(frame.place?.row ?? 0)
                width: root.spanX(frame.place?.column ?? 0, DesktopWidgets.sizes[frame.place?.size ?? "S"][0])
                height: root.spanY(frame.place?.row ?? 0, DesktopWidgets.sizes[frame.place?.size ?? "S"][1])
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
