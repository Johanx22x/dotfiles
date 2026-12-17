// A line of text to type, and under it what was wrong with the last try.

import QtQuick
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Line {
    id: root

    required property Model.FieldRow row

    // A filter at the top of a page is a search box already and needs no plate.
    readonly property bool bare: root.alone && root.row.live

    plated: !root.bare
    pad: root.bare ? 0 : 14
    least: root.bare ? 0 : 46
    air: root.bare ? 0 : 24

    label: root.row.label
    wants: root.worded ? 300 : root.room

    Column {
        width: Math.min(root.wants, root.room)
        spacing: 5

        TextBox {
            width: parent.width
            field: root.row
        }

        Label {
            x: 2
            width: parent.width - 4
            visible: text !== ""
            text: root.row.error || root.row.hint
            size: 12
            font.weight: Font.Normal
            color: root.row.error !== "" ? Mac.red : Mac.dim
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }
    }
}
