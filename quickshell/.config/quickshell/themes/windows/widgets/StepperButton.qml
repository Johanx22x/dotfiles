// One end of a stepper. Holding it down repeats, which is the core's HoldRepeat.

import QtQuick
import qs
import qs.components
import qs.themes.windows

Item {
    id: root

    property string symbol: ""

    signal triggered

    HoldRepeat {
        id: hold

        active: root.enabled
        onTriggered: root.triggered()
    }

    implicitWidth: Fluent.controlHeight
    implicitHeight: Fluent.controlHeight

    Rectangle {
        anchors.fill: parent

        radius: Fluent.controlRadius
        opacity: root.enabled ? 1 : Fluent.disabledOpacity

        color: {
            if (pointer.pressed)
                return Fluent.fillPress;
            if (pointer.containsMouse)
                return Fluent.fillSubtleHover;
            return "transparent";
        }

        Text {
            anchors.centerIn: parent

            text: root.symbol
            font.family: Theme.fontFamily
            font.pointSize: Fluent.glyphSmallSize
            color: Theme.textOnSurface
        }

        MouseArea {
            id: pointer

            anchors.fill: parent
            hoverEnabled: true

            enabled: root.enabled

            onPressed: hold.press()
            onReleased: hold.release()
            onCanceled: hold.release()
        }
    }
}
