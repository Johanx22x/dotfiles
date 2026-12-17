// The title of the page that is open, and the way out of the window.

import QtQuick
import qs

Item {
    id: root

    property string heading: ""

    signal closeRequested

    implicitHeight: Theme.groupHeight

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.right: closeButton.left
        anchors.verticalCenter: parent.verticalCenter

        text: root.heading
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize + 3
        font.weight: Font.Bold
        color: Theme.textOnSurface

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }

    // Close. In the corner, round, and the only control in this window that is
    // not a setting -- which is why it is a bare glyph on the glass rather
    // than a pill like everything else.
    Rectangle {
        id: closeButton

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        implicitWidth: Theme.groupHeight
        implicitHeight: Theme.groupHeight
        radius: height / 2

        color: closeMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }

        Text {
            anchors.centerIn: parent
            text: Icons.close
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: closeMouse.containsMouse ? Theme.textOnSurface : Theme.textOnSurfaceVariant

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }

        MouseArea {
            id: closeMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.closeRequested()
        }
    }
}
