// A value out of many, gone through with two arrows.

import qs.modules.settings.model as Model

Line {
    id: root

    required property Model.CycleRow row

    label: root.row.label

    Nudger {
        reading: root.row.value
        lowerSymbol: "back"
        raiseSymbol: "forward"
        onStepped: direction => root.row.stepped(direction)
    }
}
