// A number between two ends: two buttons for a short range, a slider for a long one.

import QtQuick
import qs.modules.settings.model as Model
import "../components"

Line {
    id: root

    required property Model.StepperRow row

    readonly property bool wide: (root.row.to - root.row.from) / Math.max(1, root.row.step) > 12

    label: root.row.label
    hint: root.row.hint

    Slide {
        visible: root.wide
        value: root.row.value - root.row.from
        maximum: root.row.to - root.row.from

        // Only whole steps, and each of them once.
        onMoved: value => {
            const steps = Math.round(value / root.row.step);
            const next = Math.min(root.row.to, root.row.from + steps * root.row.step);
            if (next !== root.row.value)
                root.row.moved(next);
        }
    }

    Label {
        width: Math.max(52, implicitWidth)
        height: 24
        visible: root.wide
        horizontalAlignment: Text.AlignRight
        text: root.row.shown
        size: 13.5
    }

    Nudger {
        visible: !root.wide
        reading: root.row.shown
        canLower: root.row.value > root.row.from
        canRaise: root.row.value < root.row.to
        onStepped: direction => root.row.nudge(direction * root.row.step)
    }
}
