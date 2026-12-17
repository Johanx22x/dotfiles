// One end of a stepper. Holding it down repeats, which is the core's HoldRepeat.

import QtQuick
import qs
import qs.components

Rectangle {
    id: root

    property string symbol: ""

    signal triggered

    HoldRepeat {
        id: hold

        active: root.enabled
        onTriggered: root.triggered()
    }

    implicitWidth: 26
    implicitHeight: 26

    radius: height / 2

    color: mouse.pressed && root.enabled ? Theme.primary
        : mouse.containsMouse && root.enabled ? Theme.surfaceContainerHighest
        : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    opacity: root.enabled ? 1 : 0.3

    Text {
        anchors.centerIn: parent
        text: root.symbol
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize
        font.weight: Font.Bold
        color: mouse.pressed && root.enabled ? Theme.textOnPrimary : Theme.textOnSurface

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        enabled: root.enabled

        // On press and not on click, so that holding it down can repeat.
        onPressed: hold.press()

        onReleased: hold.release()
        onCanceled: hold.release()
    }
}
