// A page in the sidebar.

import QtQuick
import qs
import qs.themes.mac
import "../components"

Rectangle {
    id: root

    required property var page
    property bool current: false

    signal clicked

    implicitHeight: Math.max(30, name.implicitHeight + 10)
    radius: 8
    color: root.current ? Theme.primary : pointer.containsMouse ? Mac.film : "transparent"

    Tile {
        id: tile
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        title: root.page.title
        glyph: root.page.glyph
    }

    Label {
        id: name
        x: tile.x + tile.width + 10
        width: parent.width - x - 8
        height: parent.height
        text: root.page.title
        size: 13.5
        color: root.current ? Theme.textOnPrimary : Mac.ink
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
