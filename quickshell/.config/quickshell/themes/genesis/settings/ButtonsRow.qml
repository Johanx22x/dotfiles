pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.genesis.settings

Item {
    id: root

    required property Model.ButtonsRow row

    // With nothing beside them the buttons start where the text would.
    readonly property bool alone: root.row.label === "" && root.row.text === ""

    implicitHeight: Math.max(Theme.groupHeight, said.implicitHeight + 10)

    Row {
        id: labelRow

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.itemSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.glyph !== ""
            text: root.row.glyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: Theme.textOnSurfaceVariant
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.row.label
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: Theme.textOnSurface
        }
    }

    Text {
        id: said

        anchors.left: labelRow.right
        anchors.leftMargin: labelRow.width > 0 ? Theme.itemSpacing : 0
        anchors.right: buttons.left
        anchors.rightMargin: Theme.itemSpacing
        anchors.verticalCenter: parent.verticalCenter

        text: root.row.text
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize - 1
        color: Tones.of(root.row.tone)
    }

    Row {
        id: buttons

        x: root.alone ? Theme.groupPadding : root.width - buttons.width - Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Repeater {
            model: root.row.buttons

            Button {
                required property var modelData

                anchors.verticalCenter: parent?.verticalCenter
                entry: modelData
                onActivated: id => root.row.pressed(id)
            }
        }
    }
}
