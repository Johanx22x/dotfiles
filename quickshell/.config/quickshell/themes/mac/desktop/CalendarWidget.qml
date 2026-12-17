pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.clock
import qs.themes.mac
import "../components"

// The day, or the whole month.
Widget {
    id: root

    Loader {
        anchors.fill: parent
        sourceComponent: root.size === "S" ? day : month
    }

    Component {
        id: day

        Item {
            Label { width: parent.width; text: Qt.formatDate(Time.now, "dddd"); size: 13; font.weight: Font.DemiBold; color: "#ff6961" }
            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: Time.now.getDate()
                size: 52
                font.weight: Font.DemiBold
                font.letterSpacing: -2
            }
            Label { anchors.bottom: parent.bottom; text: Qt.formatDate(Time.now, "MMMM"); size: 13; color: Qt.rgba(1, 1, 1, 0.66) }
        }
    }

    Component {
        id: month

        Item {
            Month { id: days }

            Label { id: name; text: Qt.formatDate(Time.now, "MMMM"); size: 16; font.weight: Font.DemiBold }
            Label { anchors.right: parent.right; text: Time.now.getFullYear(); size: 14; color: Qt.rgba(1, 1, 1, 0.66) }

            Grid {
                id: grid

                readonly property real side: parent.width / 7
                readonly property int weeks: Math.ceil(days.days.length / 7)

                anchors.top: name.bottom
                anchors.topMargin: 8
                columns: 7

                Repeater {
                    model: days.weekdays

                    Label {
                        required property int modelData

                        width: grid.side
                        height: 22
                        horizontalAlignment: Text.AlignHCenter
                        text: Qt.locale().dayName(modelData, Locale.NarrowFormat)
                        size: 11.5
                        color: Qt.rgba(1, 1, 1, 0.56)
                    }
                }

                Repeater {
                    model: days.days

                    Item {
                        id: cell

                        required property var modelData

                        width: grid.side
                        height: Math.floor((parent.parent.height - grid.y - 22) / grid.weeks)

                        Rectangle {
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            radius: 14
                            visible: cell.modelData.today
                            color: Mac.red
                        }
                        Label {
                            anchors.centerIn: parent
                            text: cell.modelData.day
                            size: 13
                            font.weight: cell.modelData.today ? Font.Bold : Font.Medium
                            color: cell.modelData.inMonth ? Mac.ink : Qt.rgba(1, 1, 1, 0.28)
                        }
                    }
                }
            }
        }
    }
}
