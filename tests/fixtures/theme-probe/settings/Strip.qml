// Any item at all: its kind and its name on a magenta strip, and under it whatever
// it holds. Nothing in it can be used.

import QtQuick
import qs.modules.settings.model as Model

Rectangle {
    id: root

    required property Model.SettingsItem row

    // Only a section and a group hold anything, and the base type does not say so.
    readonly property var holder: root.row

    implicitHeight: 24 + (held.visible ? held.implicitHeight : 0)
    color: "#ff00ff"
    border.width: 2
    border.color: "#000000"
    opacity: root.enabled ? 1 : 0.4

    Text {
        x: 4
        height: 24
        verticalAlignment: Text.AlignVCenter
        text: `${root.row.kind}: ${root.row.label}`
        color: "#ffff00"
    }

    ItemList {
        id: held

        x: 12
        y: 24
        width: parent.width - 14
        visible: held.items.length > 0
        items: root.holder.items ?? []
    }
}
