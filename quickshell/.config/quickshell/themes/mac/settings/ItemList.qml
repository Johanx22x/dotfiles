// A run of items, one under the other: a page, a section or an open group.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick

Column {
    id: root

    property var items: []
    property bool alone: false
    property real indent: 0

    // The kind above the first one, for a group that has no heading of its own.
    property string above: ""

    readonly property var shown: root.items.filter(item => item.visible)

    Repeater {
        model: ScriptModel {
            values: [...root.items]
        }

        ItemDrawing {
            id: drawing

            required property var modelData
            readonly property int at: root.shown.indexOf(drawing.modelData)

            entry: drawing.modelData
            alone: root.alone
            indent: root.indent
            before: drawing.at > 0 ? root.shown[drawing.at - 1].kind : root.above
        }
    }
}
