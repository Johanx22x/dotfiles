// A card whose answer is one of a list too long to show. The buttons say which way
// to go and never what comes next: only the page has the list.

import qs.modules.settings.model as Model

Card {
    id: root

    required property Model.CycleRow row

    glyph: root.row.glyph
    label: root.row.label
    lights: true
    wants: box.natural

    Spinner {
        id: box

        room: root.room
        reading: root.row.value
        onStepped: direction => root.row.stepped(direction)
    }
}
