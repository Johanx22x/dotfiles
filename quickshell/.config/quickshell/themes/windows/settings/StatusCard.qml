// What a page opens with, drawn like the top of Windows Update: no card, a large
// glyph, the answer in Subtitle and the one accent button of the page.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows
import qs.themes.windows.settings

Drawing {
    id: root

    required property Model.StatusCard row

    readonly property color ink: Inks.of(root.row.tone, Theme.textOnSurface)

    implicitHeight: Math.max(words.implicitHeight, mark.implicitHeight, Fluent.userAvatar)
        + 2 * Fluent.cardPadding
    opacity: root.enabled ? 1 : Fluent.disabledOpacity

    Text {
        id: mark

        anchors.verticalCenter: parent.verticalCenter
        width: visible ? Fluent.userAvatar : 0
        horizontalAlignment: Text.AlignHCenter
        visible: text !== ""
        text: root.row.glyph
        font.family: Theme.fontFamily
        font.pointSize: Fluent.titleSize * 1.4
        color: root.row.busy ? Theme.textOnSurfaceVariant : root.ink
    }

    Column {
        id: words

        anchors.left: mark.right
        anchors.leftMargin: mark.visible ? Fluent.cardIconGap : 0
        anchors.right: button.visible ? button.left : parent.right
        anchors.rightMargin: button.visible ? Fluent.cardActionGutter : 0
        anchors.verticalCenter: parent.verticalCenter

        Text {
            width: parent.width
            text: root.row.title
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pointSize: Fluent.subtitleSize
            font.weight: Fluent.strongWeight
            color: root.ink
        }

        Repeater {
            model: root.row.lines

            Text {
                required property var modelData

                width: words.width
                text: modelData.text
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pointSize: Fluent.bodySize
                color: Inks.of(modelData.tone ?? "", Theme.textOnSurfaceVariant)
            }
        }
    }

    BusyLine {
        anchors.left: words.left
        anchors.right: words.right
        anchors.bottom: parent.bottom
        running: root.row.busy
    }

    Button {
        id: button

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        visible: root.row.actionText !== ""
        entry: ({
            id: "action",
            text: root.row.actionText,
            glyph: root.row.actionGlyph,
            enabled: root.row.actionEnabled,
            filled: true
        })
        onPressed: root.row.triggered()
    }
}
