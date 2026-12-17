// The arrangement of the screens, on a card, as Windows' Display page opens with
// it. A screen is moved by its pointer offset and not by a drag handler: assigning
// to x and y would break the bindings that draw it from the draft.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs.modules.settings.model as Model
import qs.themes.windows

Drawing {
    id: root

    required property Model.MonitorMap row

    implicitHeight: 260

    // The rectangle of desktop that is on the map, with room around the screens to
    // put one in.
    readonly property rect around: {
        const screens = root.row.screens;
        if (screens.length === 0)
            return Qt.rect(0, 0, 1920, 1080);
        const air = 500;
        const x = Math.min(...screens.map(screen => screen.x)) - air;
        const y = Math.min(...screens.map(screen => screen.y)) - air;
        return Qt.rect(x, y,
            Math.max(...screens.map(screen => screen.x + screen.width)) + air - x,
            Math.max(...screens.map(screen => screen.y + screen.height)) + air - y);
    }

    // Kept as it was while a screen is in the hand: a map that rescaled would move
    // the screen away from the pointer.
    property rect kept
    property bool holding: false
    readonly property rect desk: root.holding ? root.kept : root.around
    readonly property real zoom: Math.min(map.width / root.desk.width, map.height / root.desk.height)

    Plate {
        id: map

        anchors.fill: parent
        anchors.topMargin: Fluent.cardGapInset
        anchors.bottomMargin: Fluent.cardGapInset
        housed: !root.nested
        clip: true
        opacity: root.enabled ? 1 : Fluent.disabledOpacity

        Item {
            id: desk

            anchors.centerIn: parent
            width: root.desk.width * root.zoom
            height: root.desk.height * root.zoom

            Repeater {
                model: ScriptModel {
                    values: [...root.row.screens]
                    objectProp: "name"
                }

                MonitorTile {
                    id: tile

                    required property var modelData

                    x: (tile.modelData.x - root.desk.x) * root.zoom
                    y: (tile.modelData.y - root.desk.y) * root.zoom
                    width: Math.max(8, tile.modelData.width * root.zoom)
                    height: Math.max(8, tile.modelData.height * root.zoom)

                    name: tile.modelData.name
                    size: `${Math.round(tile.modelData.width)} × ${Math.round(tile.modelData.height)}`
                    focused: tile.modelData.focused ?? false
                    moved: tile.modelData.moved ?? false
                    held: hand.pressed

                    MouseArea {
                        id: hand

                        // From the pointer to the screen's corner, in desktop pixels.
                        property point reach

                        anchors.fill: parent
                        preventStealing: true
                        cursorShape: Qt.SizeAllCursor

                        function spot(x: real, y: real): point {
                            const at = hand.mapToItem(desk, x, y);
                            return Qt.point(at.x / root.zoom, at.y / root.zoom);
                        }

                        function letGo(): void {
                            root.holding = false;
                            root.row.drop();
                        }

                        onPressed: mouse => {
                            root.kept = root.around;
                            root.holding = true;
                            const at = hand.spot(mouse.x, mouse.y);
                            hand.reach = Qt.point(tile.modelData.x - at.x, tile.modelData.y - at.y);
                        }
                        onPositionChanged: mouse => {
                            const at = hand.spot(mouse.x, mouse.y);
                            root.row.moveTo(tile.modelData.name,
                                at.x + hand.reach.x, at.y + hand.reach.y, 12 / root.zoom);
                        }
                        onReleased: hand.letGo()
                        onCanceled: hand.letGo()
                    }
                }
            }
        }
    }
}
