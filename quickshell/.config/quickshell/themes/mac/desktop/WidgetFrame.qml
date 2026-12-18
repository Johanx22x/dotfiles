import QtQuick
import qs.modules.desktop
import qs.themes.mac
import "../components"

// The box a widget is in: its background, and everything that happens to it
// while the desktop is being edited.
//
// EVERYTHING INSIDE IS DRAWN FOR A CELL OF 128 AND SCALED, so the size option
// makes a widget bigger and never makes it a different one.
Item {
    id: root

    required property var desktop
    required property var ghost
    required property var widget
    required property int number
    property real slotX: 0
    property real slotY: 0

    readonly property string kind: root.widget?.kind ?? ""
    readonly property string size: root.widget?.size ?? "S"
    readonly property real factor: root.desktop.cell / 128
    readonly property bool editing: root.desktop.editing
    readonly property string style: Mac.widgetStyle
    readonly property bool dragging: pointer.drag.active

    x: root.slotX
    y: root.slotY
    z: root.dragging ? 3 : 0
    scale: root.dragging ? 1.04 : 1

    Behavior on x {
        enabled: !root.dragging
        NumberAnimation { duration: 300; easing.type: Easing.Bezier; easing.bezierCurve: Mac.spring }
    }
    Behavior on y {
        enabled: !root.dragging
        NumberAnimation { duration: 300; easing.type: Easing.Bezier; easing.bezierCurve: Mac.spring }
    }
    Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut } }
    Behavior on height { NumberAnimation { duration: 300; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut } }
    Behavior on scale { NumberAnimation { duration: 150 } }

    SequentialAnimation on rotation {
        running: root.editing && !root.dragging
        loops: Animation.Infinite
        onRunningChanged: if (!running)
            root.rotation = 0
        NumberAnimation { to: root.number % 2 ? 0.45 : -0.45; duration: 140; easing.type: Easing.InOutSine }
        NumberAnimation { to: root.number % 2 ? -0.45 : 0.45; duration: 140; easing.type: Easing.InOutSine }
    }

    Glass {
        id: box

        anchors.fill: parent
        visible: root.style !== "bare"
        screen: root.desktop.modelData
        screenX: root.x
        screenY: root.y
        radius: root.desktop.cell * 0.17
        frosted: root.style === "glass"
        density: 0.5
    }

    Item {
        anchors.centerIn: parent
        width: root.width / root.factor
        height: root.height / root.factor
        scale: root.factor
        enabled: !root.editing

        Loader {
            id: content

            anchors.fill: parent
            source: root.kind === "" ? "" : `${root.kind.charAt(0).toUpperCase()}${root.kind.slice(1)}Widget.qml`
            onLoaded: {
                content.item.size = Qt.binding(() => root.size);
                if ("bare" in content.item)
                    content.item.bare = Qt.binding(() => root.style === "bare");
            }
        }
    }

    // ---------------- Editing --------------------------------------------

    MouseArea {
        id: pointer

        anchors.fill: parent
        enabled: root.editing
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        drag.target: root
        drag.threshold: 4

        property int column: -1
        property int row: -1

        onPressed: {
            root.forceActiveFocus();
            column = -1;
            const place = root.desktop.places[root.number];
            root.ghost.column = place.column;
            root.ghost.row = place.row;
            root.ghost.size = root.size;
        }
        onPositionChanged: {
            if (!root.dragging)
                return;
            root.ghost.visible = true;
            const d = root.desktop;
            const c = Math.round((root.x - d.left) / d.pitchX);
            const r = Math.round((root.y - d.top) / d.pitchY);
            if (!DesktopWidgets.fits(DesktopWidgets.others(d.key, root.number, d.columns, d.rows), root.size, c, r, d.columns, d.rows))
                return;
            column = c;
            row = r;
            root.ghost.column = c;
            root.ghost.row = r;
        }
        onReleased: settle()
        onCanceled: settle()

        // The drag wrote over the bindings of x and y, so they are put back.
        function settle(): void {
            root.ghost.visible = false;
            if (column >= 0)
                DesktopWidgets.move(root.desktop.key, root.number, column, row, root.desktop.columns, root.desktop.rows);
            column = -1;
            root.x = Qt.binding(() => root.slotX);
            root.y = Qt.binding(() => root.slotY);
        }
    }

    Keys.enabled: root.editing
    Keys.onPressed: event => {
        const step = { [Qt.Key_Left]: [-1, 0], [Qt.Key_Right]: [1, 0], [Qt.Key_Up]: [0, -1], [Qt.Key_Down]: [0, 1] }[event.key];
        if (!step)
            return;
        event.accepted = true;
        const d = root.desktop;
        const place = d.places[root.number];
        DesktopWidgets.move(d.key, root.number, place.column + step[0], place.row + step[1], d.columns, d.rows);
    }

    Rectangle {
        anchors.fill: parent
        radius: root.desktop.cell * 0.17
        visible: root.editing && root.activeFocus
        color: "transparent"
        border.width: 2
        border.color: Mac.ink
    }

    RoundButton {
        x: -9
        y: -9
        width: 28
        height: 28
        visible: root.editing
        symbol: "minus"
        symbolSize: 13
        symbolColor: Mac.chipInk
        fill: Mac.chip
        hoverFill: "#ffffff"
        onClicked: DesktopWidgets.remove(root.desktop.key, root.number)
    }

    Rectangle {
        x: parent.width - width + 6
        y: parent.height - height + 9
        width: sizeName.implicitWidth + 22
        height: 28
        radius: 14
        visible: root.editing && (DesktopWidgets.describe(root.kind)?.sizes.length ?? 0) > 1
        color: sizePointer.containsMouse ? "#ffffff" : Mac.chip

        Label {
            id: sizeName

            anchors.centerIn: parent
            text: ({ S: "Small", M: "Medium", L: "Large" })[root.size]
            size: 13
            font.weight: Font.DemiBold
            color: Mac.chipInk
        }
        MouseArea {
            id: sizePointer

            anchors.fill: parent
            hoverEnabled: true
            onClicked: DesktopWidgets.resize(root.desktop.key, root.number, root.desktop.columns, root.desktop.rows)
        }
    }
}
