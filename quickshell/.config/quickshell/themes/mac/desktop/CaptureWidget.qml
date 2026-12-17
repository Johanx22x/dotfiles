pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.recorder
import qs.themes.mac
import "../components"

Widget {
    id: root

    Label { text: "Capture"; size: 13; font.weight: Font.DemiBold; color: Qt.rgba(1, 1, 1, 0.66) }

    component Key: Column {
        id: key

        property string symbol: ""
        property string text: ""
        property bool recording: false
        signal clicked

        width: parent.width / 4
        spacing: 6

        RoundButton {
            anchors.horizontalCenter: parent.horizontalCenter
            width: 44
            height: 44
            symbol: key.symbol
            symbolSize: 20
            fill: key.recording ? Mac.red : Mac.film2
            hoverFill: key.recording ? Mac.red : Mac.film3
            onClicked: key.clicked()
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            text: key.text
            size: 12
        }
    }

    Row {
        anchors.bottom: parent.bottom
        width: parent.width

        Key {
            symbol: "display"
            text: RecorderState.recording ? "Stop" : "Display"
            recording: RecorderState.recording
            onClicked: {
                if (RecorderState.recording)
                    RecorderState.stop();
                else
                    MacState.record("display");
            }
        }
        Key { symbol: "window"; text: "Window"; onClicked: MacState.record("window") }
        Key { symbol: "region"; text: "Region"; onClicked: MacState.record("region") }
        Key { symbol: "replay"; text: `Last ${ReplayState.seconds} s`; onClicked: MacState.saveReplay() }
    }
}
