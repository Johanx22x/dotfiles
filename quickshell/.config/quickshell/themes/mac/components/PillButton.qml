import QtQuick
import qs
import qs.themes.mac

Rectangle {
    id: root

    property string text: ""
    property bool primary: false
    property bool danger: false
    property real size: 13.5
    signal clicked

    implicitWidth: label.implicitWidth + 28
    implicitHeight: 34
    radius: 10
    color: root.danger ? "#ff5a52" : root.primary ? Theme.primary : Mac.film2
    opacity: root.enabled ? 1 : 0.5

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: pointer.pressed ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.12)
        visible: pointer.containsMouse
    }

    Label {
        id: label

        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 16)
        text: root.text
        size: root.size
        font.weight: Font.DemiBold
        color: root.danger ? "#ffffff" : root.primary ? Theme.textOnPrimary : Mac.ink
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
