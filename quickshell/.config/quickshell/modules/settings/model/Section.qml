// A titled part of a page.

import QtQuick
import "items.js" as Items

SettingsItem {
    id: root

    kind: "section"

    property string title: ""

    property string actionText: ""
    property string actionGlyph: ""

    signal actionTriggered

    default property list<QtObject> content
    readonly property var items: Items.flat(root.content)
}
