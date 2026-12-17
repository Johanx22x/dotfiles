// Items, one under another.

import QtQuick

Column {
    id: root

    property var items: []

    spacing: 2

    Repeater {
        model: root.items

        ItemDrawing {
            required property var modelData

            entry: modelData
        }
    }
}
