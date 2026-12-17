// How loud something is right now, as a row of ticks.

import QtQuick
import qs

Item {
    id: root

    // As PipeWire gives it, 0 to 1 and linear.
    property real peak: 0
    property bool active: true
    property color accent: Theme.primary
    readonly property real level: root.active ? Volume.loudness(root.peak) : 0

    // From here up it is about to clip.
    readonly property real hotFrom: 0.95

    implicitHeight: 4

    property real shown: root.level

    Behavior on shown {
        NumberAnimation { duration: 90; easing.type: Easing.OutQuad }
    }

    Row {
        id: ticks

        anchors.fill: parent
        spacing: 3

        // From the width rather than a fixed count, so the ticks keep their
        // size when the window is resized instead of stretching. 4 wide on a
        // pitch of 7.
        readonly property int count: Math.max(1, Math.floor((width + spacing) / 7))

        Repeater {
            model: ticks.count

            delegate: Rectangle {
                required property int index

                // Through the id and not through `parent`: a delegate is
                // reparented on the way into the Row, so a binding that reads
                // parent.count evaluates once against nothing.
                readonly property real position: (index + 1) / ticks.count
                readonly property bool lit: root.shown >= position

                width: 4
                height: root.height
                radius: 1

                color: !lit ? Theme.surfaceContainerHighest
                    : position > root.hotFrom ? Theme.warning
                    : root.accent

                Behavior on color {
                    ColorAnimation { duration: Theme.animDuration }
                }
            }
        }
    }
}
