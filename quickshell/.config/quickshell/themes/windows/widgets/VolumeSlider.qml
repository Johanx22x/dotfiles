// A slider on a rail, with an optional notch at one value. What a drag and a turn of
// the wheel come to is the core's SliderValue.

import QtQuick
import qs
import qs.components
import qs.themes.windows

Item {
    id: root

    property alias value: slider.value
    property alias maximum: slider.maximum
    property alias step: slider.step
    property alias wheelEnabled: slider.wheelEnabled

    // Where to draw a mark, in the units of `value`. Below zero there is none.
    property real notch: -1
    property color accent: Theme.primary
    property color notchColor: Theme.surface

    signal moved(real value)

    SliderValue {
        id: slider

        onMoved: value => root.moved(value)
    }

    implicitHeight: Fluent.sliderRowHeight

    // How far the thumb's centre may travel, and the shape of everything else
    // on the rail. The rail is full width; the thumb's centre runs from one
    // radius in to one radius from the far end, which is what makes a slider
    // at 0 look like a thumb sitting AT the start rather than half off it.
    readonly property real travel: Math.max(0, root.width - Fluent.sliderThumb)
    readonly property real thumbX: root.travel * slider.fraction
    readonly property real thumbCentre: root.thumbX + Fluent.sliderThumb / 2

    opacity: root.enabled ? 1 : Fluent.disabledOpacity

    // The rail, unfilled. Full width and behind everything else.
    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        height: Fluent.sliderTrackHeight
        radius: Fluent.sliderTrackRadius
        antialiasing: true

        color: Theme.outline
    }

    // The rail, filled. It stops at the thumb's centre and the thumb covers
    // the stub that is left at zero.
    Rectangle {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        width: root.thumbCentre
        height: Fluent.sliderTrackHeight
        radius: Fluent.sliderTrackRadius
        antialiasing: true

        color: root.accent
    }

    // The mark for a range whose interesting point is not at either end: 1.0
    // on a slider that goes to 1.5, the line between the hardware's idea of
    // full and gain applied in software. It is drawn in whatever is BEHIND the
    // slider so that it reads as a gap cut through the rail rather than as a
    // third colour on it.
    Rectangle {
        readonly property real fraction: root.maximum > 0
            ? root.notch / root.maximum
            : 0

        anchors.verticalCenter: parent.verticalCenter

        visible: root.notch > 0 && fraction < 1
        x: root.travel * fraction + Fluent.sliderThumb / 2 - width / 2
        width: 2
        height: Fluent.sliderTrackHeight

        color: root.notchColor
    }

    Rectangle {
        id: thumb

        anchors.verticalCenter: parent.verticalCenter

        x: root.thumbX
        width: Fluent.sliderThumb
        height: Fluent.sliderThumb
        radius: width / 2
        antialiasing: true

        color: Theme.surfaceContainerHighest

        // The lit edge, flat rather than the three-pixel gradient the bigger
        // controls carry: at 22px round there is no top for an absolute
        // gradient stop to sit in.
        border.width: 1
        border.color: Qt.alpha(Theme.textOnSurface, Fluent.elevationTop)

        Rectangle {
            id: dot

            anchors.centerIn: parent

            width: pointer.pressed
                ? Fluent.sliderDotPress
                : (pointer.containsMouse ? Fluent.sliderDotHover : Fluent.sliderDotRest)
            height: width
            radius: width / 2
            antialiasing: true

            color: root.accent

            // 250ms out, 167ms back. Both of Microsoft's, and the asymmetry is
            // in the source rather than a flourish: the PointerOver and
            // Pressed storyboards are SplineDoubleKeyFrames at
            // ControlNormalAnimationDuration and the return to rest is at
            // ControlFastAnimationDuration. The duration reads the POINTER and
            // not the dot's current width, so that it is decided by where the
            // animation is going rather than by where it happens to be when it
            // is asked.
            Behavior on width {
                NumberAnimation {
                    duration: (pointer.containsMouse || pointer.pressed)
                        ? Fluent.normalMs
                        : Fluent.fastMs
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Fluent.easeOut
                }
            }
        }
    }

    // THE WHOLE CONTROL IS THE TARGET, not the four pixels of rail. A 4px
    // track is not something anybody can hit, which is why the row height is
    // 32 and why this fills it.
    MouseArea {
        id: pointer

        anchors.fill: parent

        enabled: root.enabled
        hoverEnabled: true

        // NO cursorShape, AND THAT IS THE WINDOWS ANSWER. Windows never puts a
        // pointing hand on a control: not on a slider, a button, a list row, a
        // menu item or a toggle. The hand is a web habit and the one place the
        // shell shows it is a hyperlink. Leaving the property unset means the
        // arrow, which is what a real slider does under the pointer.

        function seek(x: real): void {
            if (root.travel <= 0)
                return;

            slider.moveTo((x - Fluent.sliderThumb / 2) / root.travel);
        }

        onPressed: mouse => pointer.seek(mouse.x)
        onPositionChanged: mouse => {
            if (pointer.pressed)
                pointer.seek(mouse.x);
        }

        onWheel: event => {
            event.accepted = slider.wheel(event.angleDelta.y);
        }
    }
}
