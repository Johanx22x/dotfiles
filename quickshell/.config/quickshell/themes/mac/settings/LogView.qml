// The output of a command, read from the end.

import QtQuick
import qs
import qs.components as Core
import qs.modules.settings.model as Model
import qs.themes.mac

Drawing {
    id: root

    required property Model.LogView row

    implicitHeight: root.row.text === "" ? 0 : box.height + 2 * root.pad

    Rectangle {
        id: box

        x: root.lead
        y: root.pad
        width: root.width - x - root.pad
        height: Math.min(output.implicitHeight + 20, 300)
        visible: root.row.text !== ""
        radius: 8
        color: Qt.rgba(0, 0, 0, 0.25)

        Core.ScrollList {
            id: view

            function toEnd(): void {
                view.contentY = Math.max(0, view.contentHeight - view.height);
            }

            anchors.fill: parent
            contentHeight: output.implicitHeight + 20
            onContentHeightChanged: view.toEnd()
            onHeightChanged: view.toEnd()

            Text {
                id: output
                x: 12
                y: 10
                width: view.width - 24
                text: root.row.text
                textFormat: Text.PlainText
                wrapMode: Text.WrapAnywhere
                font.family: Config.fontFamily
                font.pixelSize: Mac.px(12)
                color: Mac.dim
            }
        }
    }
}
