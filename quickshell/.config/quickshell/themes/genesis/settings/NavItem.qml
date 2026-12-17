// One page in the rail.
//
// The MouseArea prevents stealing because the rail scrolls: without it, a click sent
// while the list is still moving after a wheel notch is taken by the Flickable and the
// page never opens. tests/wheel-and-click.py measures it.

import QtQuick
import qs

Rectangle {
    id: root

    property string glyph: ""
    property string label: ""
    property bool selected: false

    signal clicked

    implicitHeight: Theme.groupHeight

    radius: Theme.groupRadius

    color: root.selected ? Theme.primaryContainer
        : mouse.containsMouse ? Theme.surfaceContainerHigh
        : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.itemSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.glyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: root.selected ? Theme.textOnPrimaryContainer : Theme.textOnSurfaceVariant

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            // Elide rather than let a long name push the glyph out of the
            // pill; see the header for why the rail's width is not this file's
            // to argue with.
            width: parent.width - parent.spacing - Theme.iconSize * 1.6
            elide: Text.ElideRight
            color: root.selected ? Theme.textOnPrimaryContainer : Theme.textOnSurface

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        // A press that wanders a few pixels is still a click and not the start of
        // a scroll. tests/wheel-and-click.py has the case.
        preventStealing: true
        onClicked: root.clicked()
    }
}
