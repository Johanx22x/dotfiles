// A card that does something when asked.
//
// With a word for it there is a Button at the right end. Without one the whole
// card is the target and a glyph stands where the button would be, like the
// chevron of a card that leads somewhere. Either way a click beside the button
// counts.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows

Card {
    id: root

    required property Model.ActionRow row

    readonly property bool named: root.row.actionText !== ""

    glyph: root.row.glyph
    label: root.row.label
    detail: root.row.description
    pressable: root.row.actionEnabled
    onActivated: root.row.triggered()

    Button {
        visible: root.named
        entry: ({
            id: "action",
            text: root.row.actionText,
            glyph: root.row.actionGlyph,
            enabled: root.row.actionEnabled
        })
        onPressed: root.row.triggered()
    }

    Text {
        visible: !root.named
        text: root.row.actionGlyph !== "" ? root.row.actionGlyph : Icons.chevronRight
        font.family: Theme.fontFamily
        font.pointSize: Fluent.glyphSmallSize
        color: Theme.textOnSurfaceVariant
    }
}
