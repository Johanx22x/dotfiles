// The answer a page opens with, and the button that asks again.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.StatusCard row

    readonly property color tone: root.ink(root.row.tone, Theme.primary)

    implicitHeight: Math.max(tile.height, words.implicitHeight) + 32

    Rectangle {
        id: tile

        x: root.lead + 2
        anchors.verticalCenter: parent.verticalCenter
        width: 44
        height: 44
        radius: 12
        color: Qt.alpha(root.tone, 0.18)

        Glyph {
            anchors.centerIn: parent
            visible: !root.row.busy
            text: root.row.glyph
            size: 24
            color: root.tone
        }

        Spinner {
            anchors.centerIn: parent
            running: root.row.busy
            size: 22
        }
    }

    Column {
        id: words

        x: tile.x + tile.width + 14
        width: (button.visible ? button.x - 16 : root.width - root.pad) - x
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3

        Label {
            width: parent.width
            text: root.row.title
            size: 16
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }

        Repeater {
            model: root.row.lines

            Label {
                required property var modelData

                width: words.width
                text: modelData.text
                size: 12.5
                font.weight: Font.Normal
                lineHeight: 1.1
                color: root.ink(modelData.tone ?? "", Mac.dim)
                wrapMode: Text.Wrap
                elide: Text.ElideNone
            }
        }
    }

    Push {
        id: button

        x: root.width - width - root.pad
        anchors.verticalCenter: parent.verticalCenter
        visible: root.row.actionText !== ""
        entry: ({ id: "", text: root.row.actionText, enabled: root.row.actionEnabled })
        onPressed: root.row.triggered()
    }
}
