// A card whose answer is a number. nudge() is the model's, and it is what knows
// where the number stops.

import qs.modules.settings.model as Model

Card {
    id: root

    required property Model.StepperRow row

    glyph: root.row.glyph
    label: root.row.label
    detail: root.row.hint
    lights: true
    wants: box.natural

    Spinner {
        id: box

        room: root.room
        reading: root.row.shown
        canLower: root.row.value > root.row.from
        canRaise: root.row.value < root.row.to
        onStepped: direction => root.row.nudge(direction * root.row.step)
    }
}
