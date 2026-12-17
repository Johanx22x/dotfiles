// The keys of a shortcut. The last one is the key and the others are held.

pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.windows
import "../widgets"

Row {
    id: root

    property var keys: []

    spacing: Fluent.textLeading

    Repeater {
        model: root.keys

        Chip {
            id: cap

            required property int index
            required property string modelData

            role: "key"
            label: cap.modelData
            filled: cap.index === root.keys.length - 1
        }
    }
}
