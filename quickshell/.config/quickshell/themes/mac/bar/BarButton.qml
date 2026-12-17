import QtQuick
import qs

// One thing in the menu bar: a pill that shows under the pointer and stays while
// what it opened is open.
Rectangle {
    id: root

    property bool open: false
    property alias containsMouse: pointer.containsMouse
    default property alias content: inside.data
    signal clicked(var mouse)

    implicitWidth: inside.implicitWidth + 16
    implicitHeight: Theme.barHeight - 8
    width: root.implicitWidth
    height: root.implicitHeight
    anchors.verticalCenter: parent?.verticalCenter
    radius: 7
    color: root.open || pointer.containsMouse ? Qt.rgba(1, 1, 1, 0.17) : "transparent"

    Row {
        id: inside

        anchors.centerIn: parent
        spacing: 7
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => root.clicked(mouse)
    }
}
