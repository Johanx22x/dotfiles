pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.clock
import qs.themes.mac
import "../components"

// A dial, or the hour with the date over it.
Widget {
    id: root

    margin: root.size === "S" ? 11 : 16

    Loader {
        anchors.fill: parent
        sourceComponent: root.size === "S" ? dial : digits
    }

    Component {
        id: digits

        Item {
            Label {
                width: parent.width
                text: Qt.formatDate(Time.now, "dddd d MMMM")
                size: 13
                font.weight: Font.DemiBold
                color: Qt.rgba(1, 1, 1, 0.66)
            }
            Label {
                anchors.bottom: parent.bottom
                anchors.bottomMargin: -8
                text: Time.text.replace(/ [AP]M$/i, "")
                size: 64
                font.weight: Font.DemiBold
                font.letterSpacing: -2
                font.features: ({ tnum: 1 })
            }
        }
    }

    Component {
        id: dial

        Rectangle {
            id: face

            readonly property color mark: root.bare ? Mac.ink : "#14151d"
            readonly property real unit: width / 100
            property date now: new Date()

            radius: width / 2
            color: root.bare ? Qt.rgba(1, 1, 1, 0.11) : "#f2f3f8"
            border.width: root.bare ? 2 : 0
            border.color: Mac.ink

            Timer {
                interval: 1000
                repeat: true
                running: face.visible
                triggeredOnStart: true
                onTriggered: face.now = new Date()
            }

            Repeater {
                model: 12

                Item {
                    required property int index

                    anchors.centerIn: parent
                    width: 2
                    height: parent.height - 12 * face.unit
                    rotation: index * 30

                    Rectangle {
                        width: 2
                        height: (parent.index % 3 ? 3 : 7) * face.unit
                        radius: 1
                        color: face.mark
                        opacity: parent.index % 3 ? 0.35 : 0.8
                    }
                }
            }

            component Hand: Rectangle {
                id: hand

                property real reach: 30
                property real tail: 0
                property real turn: 0

                x: parent.width / 2 - width / 2
                y: parent.height / 2 - hand.reach * face.unit
                height: (hand.reach + hand.tail) * face.unit
                radius: width / 2
                antialiasing: true
                color: face.mark
                transform: Rotation { origin.x: hand.width / 2; origin.y: hand.reach * face.unit; angle: hand.turn }
            }

            readonly property real minutes: face.now.getMinutes() + face.now.getSeconds() / 60

            Hand { width: 5; reach: 23; turn: (face.now.getHours() % 12 + face.minutes / 60) * 30 }
            Hand { width: 3.5; reach: 37; turn: face.minutes * 6 }
            Hand { width: 1.5; reach: 39; tail: 10; turn: face.now.getSeconds() * 6; color: Mac.red }
            Rectangle { anchors.centerIn: parent; width: 6; height: 6; radius: 3; color: Mac.red }
        }
    }
}
