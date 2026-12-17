// Items, one under another. The gap between two cards is part of the cards, so
// that rows which share one can touch.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Column {
    id: root

    property var items: []
    property bool nested: false
    property real indent: 0

    readonly property var shown: root.items.filter(item => item.visible)

    Repeater {
        model: ScriptModel {
            values: [...root.items]
        }

        ItemDrawing {
            id: drawing

            required property var modelData

            readonly property int position: root.shown.indexOf(drawing.modelData)

            entry: drawing.modelData
            nested: root.nested
            indent: root.indent
            before: root.shown[drawing.position - 1]?.kind ?? ""
            after: drawing.position < 0 ? "" : root.shown[drawing.position + 1]?.kind ?? ""
        }
    }
}
