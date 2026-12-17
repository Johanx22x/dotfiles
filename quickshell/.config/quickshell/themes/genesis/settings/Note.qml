import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.genesis.settings

Item {
    id: root

    required property Model.Note row

    implicitHeight: text.implicitHeight + 8

    Text {
        id: text

        x: Theme.groupPadding
        y: 2
        width: root.width - Theme.groupPadding * 2

        text: root.row.text
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize - 1
        color: Tones.of(root.row.tone)

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }
}
