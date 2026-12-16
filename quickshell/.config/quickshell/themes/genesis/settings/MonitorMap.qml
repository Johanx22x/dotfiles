// The screens, to scale, to be dragged into place.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs
import qs.modules.settings.model as Model

Item {
    id: root

    required property Model.MonitorMap row

    implicitHeight: 248

    Rectangle {
        id: map

        // Room around the arrangement to drag a screen into, in logical pixels.
        readonly property int margin: 600

        // Held still during a drag, or the map would rescale under the pointer.
        property var frozen: null

        readonly property var bounds: {
            if (map.frozen)
                return map.frozen;
            if (root.row.screens.length === 0)
                return { x: 0, y: 0, w: 1920, h: 1080 };

            const left = Math.min(...root.row.screens.map(s => s.x));
            const top = Math.min(...root.row.screens.map(s => s.y));
            const right = Math.max(...root.row.screens.map(s => s.x + s.width));
            const bottom = Math.max(...root.row.screens.map(s => s.y + s.height));
            return {
                x: left - map.margin,
                y: top - map.margin,
                w: right - left + map.margin * 2,
                h: bottom - top + map.margin * 2
            };
        }

        readonly property real factor: Math.min(map.width / map.bounds.w, map.height / map.bounds.h)
        readonly property real offsetX: (map.width - map.bounds.w * map.factor) / 2
        readonly property real offsetY: (map.height - map.bounds.h * map.factor) / 2

        x: Theme.groupPadding
        y: 4
        width: root.width - Theme.groupPadding * 2
        height: 240
        radius: Theme.groupRadius
        color: Qt.alpha(Theme.surfaceContainerHighest, 0.4)
        opacity: root.enabled ? 1 : 0.4

        Repeater {
            model: ScriptModel {
                values: [...root.row.screens]
                objectProp: "name"
            }

            Rectangle {
                id: tile

                required property var modelData

                readonly property bool lifted: grip.pressed || tile.modelData.moved

                x: (tile.modelData.x - map.bounds.x) * map.factor + map.offsetX
                y: (tile.modelData.y - map.bounds.y) * map.factor + map.offsetY
                width: Math.max(8, tile.modelData.width * map.factor)
                height: Math.max(8, tile.modelData.height * map.factor)
                radius: 6
                color: tile.lifted ? Qt.alpha(Theme.primary, 0.28) : Theme.surfaceContainerHigh
                border.width: tile.modelData.focused ? 2 : 1
                border.color: tile.lifted ? Theme.primary : Theme.outlineVariant

                Column {
                    anchors.centerIn: parent
                    spacing: 2

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: tile.modelData.name
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize - 1
                        font.weight: Font.Bold
                        color: Theme.textOnSurface
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        visible: tile.height > 44
                        text: `${Math.round(tile.modelData.width)} × ${Math.round(tile.modelData.height)}`
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize - 2
                        color: Theme.textOnSurfaceVariant
                    }
                }

                MouseArea {
                    id: grip

                    property point grab
                    property point origin

                    anchors.fill: parent
                    preventStealing: true
                    cursorShape: grip.pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                    onPressed: mouse => {
                        grip.grab = grip.mapToItem(map, mouse.x, mouse.y);
                        grip.origin = Qt.point(tile.modelData.x, tile.modelData.y);
                        map.frozen = map.bounds;
                    }
                    onPositionChanged: mouse => {
                        const at = grip.mapToItem(map, mouse.x, mouse.y);
                        root.row.moveTo(tile.modelData.name,
                            grip.origin.x + (at.x - grip.grab.x) / map.factor,
                            grip.origin.y + (at.y - grip.grab.y) / map.factor,
                            12 / map.factor);
                    }
                    onReleased: {
                        map.frozen = null;
                        root.row.drop();
                    }
                    onCanceled: {
                        map.frozen = null;
                        root.row.drop();
                    }
                }
            }
        }
    }
}
