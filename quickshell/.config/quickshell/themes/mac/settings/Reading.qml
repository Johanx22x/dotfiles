// A fact: its name on the left and what it is on the right.

import QtQuick
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.Reading row

    implicitHeight: Math.max(36, value.implicitHeight + 16)

    Label {
        id: name
        x: root.lead
        width: Math.min(implicitWidth, root.width / 2)
        height: parent.height
        text: root.row.label
    }

    Label {
        id: value
        x: name.x + name.width + 20
        width: root.width - x - root.pad
        height: parent.height
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideMiddle
        text: root.row.value
        font.weight: Font.Normal
        color: root.ink(root.row.tone, Mac.dim)
    }
}
