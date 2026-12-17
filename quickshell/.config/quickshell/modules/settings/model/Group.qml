// Items kept together inside a section, for two reasons that can both apply: the
// list is long and should scroll on its own (`long`), or it is put away until
// somebody asks for it (`collapsible`).

import QtQuick
import "items.js" as Items

SettingsItem {
    id: root

    kind: "group"

    property string detail: ""

    property bool long: false
    property bool collapsible: false
    property bool expanded: !root.collapsible

    default property list<QtObject> content
    readonly property var items: Items.flat(root.content)

    signal toggled

    // A page that opens one group at a time decides for itself what is expanded
    // and only listens; one with nothing to decide binds to nothing.
    function toggle(): void {
        root.toggled();
    }
}
