// What a command is printing, in a well darker than the cards. It follows the end,
// which is the part that is happening.

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model
import qs.themes.windows

Drawing {
    id: root

    required property Model.LogView row

    readonly property real wanted: output.implicitHeight + 2 * Fluent.controlPaddingH

    implicitHeight: root.row.text === "" ? 0
        : Math.min(root.wanted, Fluent.longListHeight) + 2 * Fluent.cardGapInset

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: Fluent.cardGapInset
        anchors.bottomMargin: Fluent.cardGapInset
        anchors.leftMargin: root.nested ? root.indent : 0
        anchors.rightMargin: root.nested ? Fluent.cardPadding : 0
        visible: root.row.text !== ""
        radius: Fluent.controlRadius
        color: Qt.darker(Theme.surface, 1.25)
        border.width: 1
        border.color: Theme.outlineVariant

        ScrollList {
            id: view

            anchors.fill: parent
            anchors.margins: 1
            contentHeight: root.wanted
            onContentHeightChanged: contentY = Math.max(0, contentHeight - height)
            onHeightChanged: contentY = Math.max(0, contentHeight - height)

            Text {
                id: output

                x: Fluent.controlPaddingH
                y: Fluent.controlPaddingH
                width: view.width - 2 * Fluent.controlPaddingH
                text: root.row.text
                wrapMode: Text.WrapAnywhere
                font.family: Theme.fontFamily
                font.pointSize: Fluent.captionSize
                color: Theme.textOnSurfaceVariant
            }
        }
    }
}
