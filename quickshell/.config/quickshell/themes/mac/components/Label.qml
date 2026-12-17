import QtQuick
import qs
import qs.themes.mac

Text {
    property real size: 14

    font.family: Theme.fontFamily
    font.pixelSize: Mac.px(size)
    font.weight: Font.Medium
    color: Mac.ink
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
