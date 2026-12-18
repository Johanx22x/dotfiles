pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.desktop
import qs.themes.mac
import "../components"

// What can be put on the desktop. A click adds one to this monitor in the first
// place that has room, and from there it is dragged.
Glass {
    id: root

    required property var desktop

    readonly property var symbols: ({
        clock: "clock", calendar: "calendar", music: "note", system: "cpu", batteries: "battery",
        timer: "timer", shelf: "shelf", capture: "display", updates: "update", github: "branch",
        replays: "replay", screenshots: "camera", playing: "gamepad"
    })
    readonly property var words: ({ S: "Small", M: "Medium", L: "Large" })
    readonly property int perRow: root.desktop.width < 960 ? 5 : 9
    property string full: ""

    width: Math.min(root.perRow > 5 ? 1000 : 600, root.desktop.width - 20)
    height: inside.implicitHeight + 30
    screen: root.desktop.modelData
    screenX: (root.desktop.width - width) / 2
    screenY: root.desktop.height - height - 12

    NumberAnimation on opacity { from: 0; to: 1; duration: 200 }

    Timer {
        id: forget

        interval: 1600
        onTriggered: root.full = ""
    }

    Column {
        id: inside

        x: 16
        y: 15
        width: parent.width - 32
        spacing: 12

        Item {
            width: parent.width
            height: 34

            Label {
                id: title

                height: parent.height
                text: "Widgets"
                font.weight: Font.Bold
            }
            Label {
                anchors.left: title.right
                anchors.leftMargin: 10
                height: parent.height
                width: parent.width - title.width - done.width - 30
                text: "Click one to add it, then drag it to its place. Tab picks a widget; arrows move it, S M L size it, Delete takes it off"
                size: 13
                color: Mac.dim
                font.weight: Font.Normal
            }
            PillButton {
                id: done

                anchors.right: parent.right
                text: "Done"
                primary: true
                onClicked: DesktopWidgets.done()
            }
        }

        Grid {
            id: grid

            width: parent.width
            columns: root.perRow
            spacing: 10

            Repeater {
                model: DesktopWidgets.kinds

                Rectangle {
                    id: card

                    required property var modelData

                    width: (grid.width - (root.perRow - 1) * 10) / root.perRow
                    height: 92
                    radius: 14
                    color: pointer.containsMouse ? Mac.film2 : Mac.film

                    Column {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 18

                        Symbol { name: root.symbols[card.modelData.kind] ?? "plus"; size: 22; color: Theme.primary }
                        // A long name ("Continue playing") takes a second line
                        // rather than running past the card.
                        Label {
                            width: parent.width
                            topPadding: 7
                            text: card.modelData.title
                            size: 13
                            font.weight: Font.DemiBold
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                        }
                        Label {
                            width: parent.width
                            text: root.full === card.modelData.kind ? "No room left"
                                : card.modelData.sizes.length > 1 ? `${card.modelData.sizes.length} sizes`
                                : root.words[card.modelData.sizes[0]]
                            size: 11.5
                            color: Mac.dim
                            font.weight: Font.Normal
                        }
                    }
                    MouseArea {
                        id: pointer

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: {
                            if (DesktopWidgets.add(root.desktop.key, card.modelData.kind, root.desktop.columns, root.desktop.rows))
                                return;
                            root.full = card.modelData.kind;
                            forget.restart();
                        }
                    }
                }
            }
        }
    }
}
