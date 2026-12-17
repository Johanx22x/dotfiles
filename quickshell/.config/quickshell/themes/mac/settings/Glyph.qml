// A glyph of the core. They are Nerd Font characters, which Inter does not have.

import QtQuick
import qs
import qs.themes.mac

Text {
    id: root

    property real size: 16

    font.family: Config.fontFamily
    font.pixelSize: Mac.px(root.size)
    color: Mac.ink
    textFormat: Text.PlainText
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    // Most of these pictures are wider than the space they claim and hang out of its right
    // side, so they are moved back by what their ink is off its centre.
    transform: Translate {
        x: root.text === "" ? 0 : ink.advanceWidth / 2 - ink.tightBoundingRect.x - ink.tightBoundingRect.width / 2
    }

    TextMetrics {
        id: ink
        font: root.font
        text: root.text
    }
}
