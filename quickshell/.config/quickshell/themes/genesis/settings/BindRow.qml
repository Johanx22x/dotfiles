pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model
import qs.themes.genesis.settings

Item {
    id: root

    required property Model.BindRow row

    implicitHeight: Math.max(30, words.implicitHeight + 8)

    Item {
        id: gutter

        x: Theme.groupPadding
        width: KeyGutter.width
        height: parent.height

        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: KeyGutter.spacing

            Repeater {
                model: root.row.keys

                Chip {
                    id: cap

                    required property int index
                    required property string modelData

                    role: "key"
                    name: cap.modelData
                    filled: cap.index === root.row.keys.length - 1
                    padding: KeyGutter.padding
                    labelFont: KeyGutter.font
                }
            }
        }
    }

    Column {
        id: words

        anchors.left: gutter.right
        anchors.leftMargin: Theme.itemSpacing * 1.5
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter

        Text {
            width: parent.width
            text: root.row.label
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 1
            color: Tones.of(root.row.tone, Theme.textOnSurface)
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: root.row.note
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            color: Theme.textOnSurfaceVariant
        }
    }
}
