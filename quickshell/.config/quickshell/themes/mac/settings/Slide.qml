// A slider: a thin track filled with the accent up to a white knob.

import QtQuick
import qs
import qs.components as Core
import qs.themes.mac

Item {
    id: root

    property alias value: reach.value
    property alias maximum: reach.maximum
    property color accent: Theme.primary

    // A value worth a mark on the track, such as the 100% of a volume that goes further.
    property real notch: 0

    signal moved(real value)

    readonly property int knob: 16
    readonly property real travel: Math.max(1, root.width - root.knob)

    implicitWidth: 160
    implicitHeight: 24

    Core.SliderValue {
        id: reach
        onMoved: value => root.moved(value)
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 5
        radius: 2.5
        color: Mac.film2

        Rectangle {
            width: root.knob / 2 + root.travel * reach.fraction
            height: parent.height
            radius: parent.radius
            color: root.accent
        }

        Rectangle {
            x: root.knob / 2 + root.travel * root.notch / root.maximum - 1
            anchors.verticalCenter: parent.verticalCenter
            width: 2
            height: 9
            radius: 1
            visible: root.notch > 0
            color: Mac.faint
        }
    }

    Rectangle {
        x: root.travel * reach.fraction
        anchors.verticalCenter: parent.verticalCenter
        width: root.knob
        height: root.knob
        radius: width / 2
        color: hand.pressed ? "#e4e4e8" : "#ffffff"
    }

    // The wheel is left alone: over a page it scrolls, and does not change a setting.
    MouseArea {
        id: hand
        anchors.fill: parent
        preventStealing: true

        function follow(x: real): void {
            reach.moveTo((x - root.knob / 2) / root.travel);
        }

        onPressed: mouse => hand.follow(mouse.x)
        onPositionChanged: mouse => hand.follow(mouse.x)
    }
}
