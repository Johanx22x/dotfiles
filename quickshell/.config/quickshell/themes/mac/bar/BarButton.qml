import QtQuick
import qs
import qs.themes.mac

// One thing in the menu bar: a pill that shows under the pointer and stays while
// what it opened is open. What goes in it is drawn for a bar of 34.
Rectangle {
    id: root

    property bool open: false
    property alias containsMouse: pointer.containsMouse
    default property alias content: inside.data
    signal clicked(var mouse)

    implicitWidth: (inside.implicitWidth + 16) * Mac.barScale
    implicitHeight: Theme.barHeight - 8
    width: root.implicitWidth
    height: root.implicitHeight
    anchors.verticalCenter: parent?.verticalCenter
    radius: 7 * Mac.barScale
    color: root.open || pointer.containsMouse ? Qt.rgba(1, 1, 1, 0.17) : "transparent"

    Row {
        id: inside

        anchors.centerIn: parent
        height: 26
        spacing: 7
        scale: Mac.barScale
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => root.clicked(mouse)
    }
}
