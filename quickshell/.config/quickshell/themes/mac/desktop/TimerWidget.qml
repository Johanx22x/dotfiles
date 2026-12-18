import QtQuick
import qs.modules.clock
import qs.themes.mac
import "../components"

Widget {
    id: root

    Ring {
        anchors.centerIn: parent
        width: parent.width
        thickness: 8
        value: Countdown.fraction
        color: Mac.amber

        Column {
            anchors.centerIn: parent

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Countdown.text
                size: 21
                font.weight: Font.DemiBold
                font.features: ({ tnum: 1 })
            }
            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Countdown.running ? "Pause" : Countdown.active ? "Resume" : "Start"
                size: 12
                color: Mac.quiet
            }
        }
        MouseArea {
            anchors.fill: parent
            onClicked: Countdown.toggle()
        }
    }
}
