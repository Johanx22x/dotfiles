// The highlight of the navigation pane, shared by its entries and the account.

import QtQuick
import qs
import qs.themes.windows

Rectangle {
    id: root

    property bool selected: false

    signal clicked

    radius: Fluent.controlRadius
    color: root.selected || pointer.containsMouse ? Fluent.fillSubtleHover : "transparent"

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: Fluent.indicatorWidth
        height: Fluent.indicatorHeight
        radius: Fluent.indicatorRadius
        visible: root.selected
        color: Theme.primary
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        // The pane scrolls, and a click that slips a few pixels is still a click.
        preventStealing: true
        onClicked: root.clicked()
    }
}
