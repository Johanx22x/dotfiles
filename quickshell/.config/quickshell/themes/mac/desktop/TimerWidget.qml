pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.clock
import qs.themes.mac
import "../components"

// The countdown, and how long it is. While it is stopped the widget offers
// three lengths, so it can be set without opening the notch. A click starts
// or pauses it, and a right click puts it back to the start.
Widget {
    id: root

    readonly property var lengths: [5, 15, 25]

    Ring {
        anchors.centerIn: parent
        width: parent.width
        thickness: 8
        value: Countdown.fraction
        color: Mac.amber

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton)
                    Countdown.cancel();
                else
                    Countdown.toggle();
            }
        }

        Column {
            anchors.centerIn: parent
            spacing: 5

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Countdown.text
                size: 21
                font.weight: Font.DemiBold
                font.features: ({ tnum: 1 })
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: Countdown.active
                text: Countdown.running ? "Pause" : "Resume"
                size: 12
                color: Mac.quiet
            }

            // Above the click that starts it, so choosing a length does not
            // also start the countdown.
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: !Countdown.active
                spacing: 4

                Repeater {
                    model: root.lengths

                    Rectangle {
                        id: choice

                        required property int modelData
                        readonly property bool chosen: Countdown.total === choice.modelData * 60

                        width: 24
                        height: 18
                        radius: 9
                        color: choice.chosen ? Mac.amber : pick.containsMouse ? Mac.film3 : Mac.film2

                        Label {
                            anchors.centerIn: parent
                            text: choice.modelData
                            size: 11
                            font.weight: Font.DemiBold
                            font.features: ({ tnum: 1 })
                            color: choice.chosen ? Mac.chipInk : Mac.ink
                        }
                        MouseArea {
                            id: pick

                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: Countdown.set(choice.modelData)
                        }
                    }
                }
            }
        }
    }
}
