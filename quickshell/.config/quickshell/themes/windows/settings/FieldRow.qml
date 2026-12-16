// Something to type. With a name it is a card with a TextBox at its end; without
// one it is the box alone, as wide as the cards, like the search over a list.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows

Card {
    id: root

    required property Model.FieldRow row

    glyph: root.row.glyph
    label: root.row.label
    bare: root.row.label === ""
    wants: Fluent.cardFieldWidth

    Column {
        width: root.room
        spacing: Fluent.textLeading

        TextBox {
            width: parent.width
            field: root.row
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: root.row.error || root.row.hint
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pointSize: Fluent.captionSize
            color: root.row.error !== "" ? Theme.critical : Theme.textOnSurfaceVariant
        }
    }
}
