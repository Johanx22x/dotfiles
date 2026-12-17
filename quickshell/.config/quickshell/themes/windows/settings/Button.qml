// One of an item's buttons, as Windows' own Button. Windows gives no colour to a
// button that destroys something; here it turns red under the pointer, because
// some of these act without asking again.

import QtQuick
import qs
import qs.components

Chip {
    id: root

    // { id, text, glyph, filled, danger, enabled }, all but the first optional.
    required property var entry

    readonly property bool warns: (root.entry.danger ?? false) && over.hovered && root.enabled

    signal pressed(string id)

    label: root.entry.text ?? ""
    glyph: root.entry.glyph ?? ""
    filled: root.warns || (root.entry.filled ?? false)
    accent: root.warns ? Theme.critical : Theme.primary
    accentText: root.warns ? Theme.textOnCritical : Theme.textOnPrimary
    enabled: root.entry.enabled !== false

    onActivated: root.pressed(root.entry.id)

    HoverHandler {
        id: over
    }
}
