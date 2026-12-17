// A card that says something. It does not light up under the pointer: in Windows
// that is how a reading is told from a button.

import qs.modules.settings.model as Model

Card {
    id: root

    required property Model.InfoRow row

    glyph: root.row.glyph
    label: root.row.label
    detail: root.row.description
}
