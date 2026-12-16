// Items one under the other.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Column {
    id: root

    property var items: []

    Repeater {
        model: ScriptModel {
            values: [...root.items]
        }

        ItemDrawing {
            required property var modelData
            required property int index

            entry: modelData
            // An explanation hangs below its own row, over the one that follows.
            z: -index
        }
    }
}
