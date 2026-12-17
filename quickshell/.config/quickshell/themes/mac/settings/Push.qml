// One button of a row, as the core describes it: text, glyph, filled, danger, enabled.

import QtQuick
import qs
import qs.themes.mac
import "../components"

PillButton {
    id: root

    property var entry: ({})

    signal pressed(string id)

    readonly property string glyph: root.entry.text ? "" : root.entry.glyph ?? ""

    implicitHeight: Math.max(28, Mac.px(13) + 13)
    implicitWidth: root.glyph !== "" ? implicitHeight : words.advanceWidth + 26
    radius: 8
    size: 13
    text: root.entry.text ?? ""
    primary: root.entry.filled ?? false

    // Red all the time would be the loudest thing in a list where every row has one.
    danger: (root.entry.danger ?? false) && over.hovered
    enabled: root.entry.enabled ?? true

    onClicked: root.pressed(root.entry.id ?? "")

    HoverHandler {
        id: over
    }

    TextMetrics {
        id: words
        font.family: Theme.fontFamily
        font.pixelSize: Mac.px(root.size)
        font.weight: Font.DemiBold
        text: root.text
    }

    Glyph {
        anchors.centerIn: parent
        text: root.glyph
        color: root.primary ? Theme.textOnPrimary : Mac.ink
    }
}
