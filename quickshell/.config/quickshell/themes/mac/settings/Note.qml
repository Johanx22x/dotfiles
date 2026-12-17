// A paragraph inside a group. A warning carries its sign and its colour.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.Note row

    readonly property bool warns: root.row.tone === "warning" || root.row.tone === "critical"
    readonly property bool follows: !root.alone && root.before !== "" && root.before !== "divider"

    // It belongs to the row over it, so nothing is drawn between the two.
    lined: root.before === "group"

    implicitHeight: words.y + words.implicitHeight + 13

    Glyph {
        id: sign
        x: root.lead
        y: words.y
        visible: root.warns
        text: Icons.alert
        size: 14
        color: root.ink(root.row.tone, Mac.dim)
    }

    Label {
        id: words
        x: root.lead + (root.warns ? sign.implicitWidth + 8 : 0)
        y: root.follows && !root.lined ? 2 : 13
        width: root.width - x - root.pad
        text: root.row.text
        size: 12.5
        font.weight: Font.Normal
        lineHeight: 1.12
        color: root.warns ? Mac.ink : root.ink(root.row.tone, Mac.dim)
        wrapMode: Text.Wrap
        elide: Text.ElideNone
    }
}
