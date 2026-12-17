// The screens as they sit on the desk, to be dragged about.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.MonitorMap row

    // After a paragraph about it, it needs neither a line nor a second margin.
    readonly property bool explained: root.before === "note"

    lined: !root.explained
    implicitHeight: root.explained ? 244 : 258

    // The part of the desk in sight: every screen, and room to drag one around them.
    readonly property rect sight: {
        const screens = root.row.screens;
        if (screens.length === 0)
            return Qt.rect(0, 0, 2560, 1440);
        const left = Math.min(...screens.map(s => s.x));
        const top = Math.min(...screens.map(s => s.y));
        const right = Math.max(...screens.map(s => s.x + s.width));
        const bottom = Math.max(...screens.map(s => s.y + s.height));
        const room = (bottom - top) * 0.2;
        return Qt.rect(left - room, top - room, right - left + 2 * room, bottom - top + 2 * room);
    }

    // It stays still during a drag. If it followed, the scale would change under the hand.
    property rect frozen
    property bool dragging: false
    readonly property rect view: root.dragging ? root.frozen : root.sight
    readonly property real zoom: Math.min(area.width / root.view.width, area.height / root.view.height)

    Rectangle {
        id: area

        anchors.fill: parent
        anchors.margins: root.pad
        anchors.topMargin: root.explained ? 0 : root.pad
        radius: 8
        color: Qt.rgba(0, 0, 0, 0.19)
        clip: true

        Item {
            id: desk

            anchors.centerIn: parent
            width: root.view.width * root.zoom
            height: root.view.height * root.zoom

            Repeater {
                model: ScriptModel {
                    values: [...root.row.screens]
                    objectProp: "name"
                }

                Rectangle {
                    id: screen

                    required property var modelData

                    x: (screen.modelData.x - root.view.x) * root.zoom + 1
                    y: (screen.modelData.y - root.view.y) * root.zoom + 1
                    width: Math.max(10, screen.modelData.width * root.zoom - 2)
                    height: Math.max(10, screen.modelData.height * root.zoom - 2)
                    z: hand.pressed ? 1 : 0
                    radius: 6
                    color: hand.pressed ? Qt.alpha(Theme.primary, 0.45) : Theme.surfaceContainerHighest
                    border.width: screen.modelData.focused || screen.modelData.moved ? 2 : 1
                    border.color: screen.modelData.moved ? Mac.amber
                        : screen.modelData.focused ? Theme.primary : Mac.film3

                    Column {
                        anchors.centerIn: parent
                        width: parent.width - 12

                        Label {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: screen.height > implicitHeight + 8
                            text: screen.modelData.name
                            size: 13
                            font.weight: Font.DemiBold
                        }

                        Label {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            visible: screen.height > 2 * implicitHeight + 12
                            text: `${Math.round(screen.modelData.width)} × ${Math.round(screen.modelData.height)}`
                            size: 12
                            font.weight: Font.Normal
                            color: Mac.dim
                        }
                    }

                    MouseArea {
                        id: hand

                        // Where the screen was taken, in the pixels of the compositor.
                        property real heldX
                        property real heldY

                        anchors.fill: parent
                        preventStealing: true
                        cursorShape: Qt.SizeAllCursor

                        function release(): void {
                            root.dragging = false;
                            root.row.drop();
                        }

                        onPressed: mouse => {
                            root.frozen = root.sight;
                            root.dragging = true;
                            const at = hand.mapToItem(desk, mouse.x, mouse.y);
                            hand.heldX = at.x / root.zoom - screen.modelData.x;
                            hand.heldY = at.y / root.zoom - screen.modelData.y;
                        }

                        onPositionChanged: mouse => {
                            const at = hand.mapToItem(desk, mouse.x, mouse.y);
                            root.row.moveTo(screen.modelData.name, at.x / root.zoom - hand.heldX,
                                at.y / root.zoom - hand.heldY, 12 / root.zoom);
                        }

                        onReleased: hand.release()
                        onCanceled: hand.release()
                    }
                }
            }
        }
    }
}
