// A short reading of label and value. Not a control, so nothing here answers the
// pointer.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.genesis.settings

Item {
    id: root

    required property Model.Reading row

    implicitHeight: 24

    Text {
        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter

        text: root.row.label
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize - 1
        color: Theme.textOnSurfaceVariant

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }

    Text {
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, root.width * 0.62)
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideMiddle

        text: root.row.value
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize - 1
        font.weight: Theme.fontWeight
        color: Tones.of(root.row.tone, Theme.textOnSurface)

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }
}
