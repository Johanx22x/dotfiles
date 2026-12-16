// How loud something is right now, as a row of ticks.

import QtQuick
import qs
import qs.themes.windows

Item {
    id: root

    // As PipeWire gives it, 0 to 1 and linear.
    property real peak: 0
    property bool active: true
    property color accent: Theme.primary
    readonly property real level: root.active ? Volume.loudness(root.peak) : 0

    // From here up it is about to clip.
    readonly property real hotFrom: 0.95

    implicitHeight: Fluent.meterHeight

    // How many ticks fit. The last one is allowed to fall off the end rather
    // than the pitch being stretched to make it fit: a meter that changed its
    // spacing with the width of the page would read as a different control on
    // a wider window.
    readonly property int ticks: Math.max(1,
        Math.floor((root.width + Fluent.meterPitch - Fluent.meterTick) / Fluent.meterPitch))

    Row {
        anchors.verticalCenter: parent.verticalCenter

        spacing: Fluent.meterPitch - Fluent.meterTick

        Repeater {
            model: root.ticks

            Rectangle {
                required property int index

                // Where this tick sits on the same 0..1 scale `level` is on.
                readonly property real at: (index + 1) / root.ticks
                readonly property bool lit: root.level >= at

                width: Fluent.meterTick
                height: Fluent.meterHeight
                radius: 1
                antialiasing: true

                color: !lit
                    ? Theme.surfaceContainerHighest
                    : (at >= root.hotFrom ? Theme.critical : root.accent)
            }
        }
    }
}
