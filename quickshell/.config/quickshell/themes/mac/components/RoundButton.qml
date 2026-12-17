import QtQuick
import qs.themes.mac

// A symbol in a circle that is only there under the pointer, unless it has a
// fill of its own.
Rectangle {
    id: root

    property string symbol: ""
    property int symbolSize: Math.round(root.width * 0.56)
    property color symbolColor: Mac.ink
    property color fill: "transparent"
    property color hoverFill: Mac.film2
    signal clicked

    width: 32
    height: 32
    radius: width / 2
    color: pointer.containsMouse ? root.hoverFill : root.fill
    opacity: root.enabled ? 1 : 0.4
    scale: pointer.pressed ? 0.92 : 1

    Behavior on scale { NumberAnimation { duration: 100 } }
    Behavior on color { ColorAnimation { duration: 120 } }

    Symbol {
        anchors.centerIn: parent
        name: root.symbol
        size: root.symbolSize
        color: root.symbolColor
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
