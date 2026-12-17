// A heading and the one rounded group that holds everything said under it.

import QtQuick
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.Section row

    readonly property bool acts: root.row.actionText !== "" || root.row.actionGlyph !== ""
    readonly property bool headed: root.row.title !== "" || root.acts
    readonly property bool first: root.before === ""

    plated: false
    opacity: 1

    // A list that has not been read yet, or came back empty, would leave a heading over nothing.
    readonly property bool empty: list.implicitHeight === 0 && !root.acts

    implicitHeight: root.empty ? 0 : group.y + group.height

    Item {
        id: heading

        // The button is taller than the title. It rises into the gap over the heading, which
        // the first one does not have.
        y: !root.first ? (root.acts ? 14 : 8) : root.acts ? action.height - height : 0
        width: parent.width
        height: root.headed ? title.implicitHeight : 0
        visible: root.headed && !root.empty

        Label {
            id: title
            x: 4
            width: parent.width - x - (root.acts ? action.width + 12 : 0)
            anchors.bottom: parent.bottom
            text: root.row.title
            size: 13
            color: Mac.dim
        }

        Push {
            id: action
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            visible: root.acts
            entry: ({ id: "", text: root.row.actionText, glyph: root.row.actionGlyph })
            onPressed: root.row.actionTriggered()
        }
    }

    Rectangle {
        id: group

        y: root.headed ? heading.y + heading.height + 7 : 0
        width: parent.width
        height: list.implicitHeight
        visible: height > 0
        radius: 12
        color: Mac.film

        ItemList {
            id: list
            width: parent.width
            items: root.row.items
        }
    }
}
