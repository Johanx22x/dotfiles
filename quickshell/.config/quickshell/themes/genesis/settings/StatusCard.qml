pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.genesis.settings

Rectangle {
    id: root

    required property Model.StatusCard row

    readonly property color tone: Tones.of(root.row.tone)

    implicitHeight: Math.max(88, words.implicitHeight + Theme.groupPadding * 2.5)
    radius: Theme.cardRadius
    color: Theme.surfaceContainer

    Rectangle {
        anchors.left: parent.left
        anchors.leftMargin: 6
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.margins: 12
        width: 4
        radius: 2
        color: root.tone
        opacity: root.row.busy ? 0.35 : 1
    }

    Text {
        id: glyph

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding * 2
        anchors.verticalCenter: parent.verticalCenter
        text: root.row.glyph
        font.family: Theme.fontFamily
        font.pointSize: Theme.iconSize * 2
        color: root.tone
        opacity: root.row.busy ? 0.45 : 1
    }

    Column {
        id: words

        anchors.left: glyph.right
        anchors.leftMargin: Theme.groupPadding * 1.5
        anchors.right: button.left
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 4

        Text {
            width: parent.width
            text: root.row.title
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize + 4
            font.weight: Font.Bold
            color: root.tone
        }

        Repeater {
            model: root.row.lines

            Text {
                required property var modelData

                width: words.width
                text: modelData.text
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize - 1
                color: Tones.of(modelData.tone ?? "")
            }
        }
    }

    Button {
        id: button

        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        visible: root.row.actionText !== ""
        entry: ({
            id: "action",
            text: root.row.actionText,
            glyph: root.row.actionGlyph,
            enabled: root.row.actionEnabled
        })
        onActivated: root.row.triggered()
    }
}
