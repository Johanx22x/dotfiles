// A slider on a rail, with an optional notch at one value. What a drag and a turn of
// the wheel come to is the core's SliderValue.

import QtQuick
import qs
import qs.components

Item {
    id: root

    property alias value: slider.value
    property alias maximum: slider.maximum
    property alias step: slider.step
    property alias wheelEnabled: slider.wheelEnabled

    // Where to draw a mark, in the units of `value`. Below zero there is none.
    property real notch: -1
    property color accent: Theme.primary
    property color railColor: Theme.surfaceContainerHighest
    property color notchColor: Theme.surface

    signal moved(real value)

    SliderValue {
        id: slider

        onMoved: value => root.moved(value)
    }

    implicitHeight: 20

    // ---------------- Rail ----------------
    Rectangle {
        id: rail

        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 6
        radius: 3
        color: root.railColor

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }

    // ---------------- Fill ----------------
    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: rail.width * slider.fraction
        height: 6
        radius: 3
        color: root.accent

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }
    }

    // ---------------- The mark ----------------
    //
    // OVER THE FILL AND UNDER THE HANDLE, which is the whole reason it is
    // written here and not before the fill: painted underneath it would
    // disappear at exactly the moment it starts to mean something, which is
    // when the fill has passed it.
    Rectangle {
        visible: root.notch > 0 && root.notch < root.maximum

        x: rail.width * (root.notch / root.maximum) - width / 2
        anchors.verticalCenter: parent.verticalCenter

        width: 2
        height: 12
        radius: 1

        color: root.notchColor

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }

    // ---------------- Handle ----------------
    Rectangle {
        x: rail.width * slider.fraction - width / 2
        anchors.verticalCenter: parent.verticalCenter

        width: 14
        height: 14
        radius: 7
        color: root.accent

        // Grows under the pointer: the handle is the thing being aimed at and
        // 14px is small for a mouse.
        scale: mouse.containsMouse || mouse.pressed ? 1.25 : 1

        Behavior on scale {
            NumberAnimation { duration: Theme.animDuration }
        }

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        // Taller than the 6px rail it covers: the row is thin and the pointer
        // is not.
        anchors.margins: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        // Both, so a click jumps and a drag follows.
        onPressed: event => root.emit(event.x)
        onPositionChanged: event => {
            if (pressed)
                root.emit(event.x);
        }

        onWheel: event => {
            event.accepted = slider.wheel(event.angleDelta.y);
        }
    }

    function emit(x: real): void {
        slider.moveTo((x + mouse.anchors.margins) / rail.width);
    }
}
