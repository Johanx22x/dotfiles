// One answer of the search, as the card that Windows uses for a link to another
// page: a glyph, a name, where it goes and a chevron. Windows answers in a list
// under the search box instead, which would need a popup.

import QtQuick
import qs
import qs.themes.windows

Card {
    id: root

    // One of SettingsModel.results.
    required property var hit

    glyph: root.hit.glyph
    label: root.hit.label
    detail: root.hit.section === "" || root.hit.section === root.hit.pageTitle
        ? root.hit.pageTitle : `${root.hit.pageTitle} › ${root.hit.section}`
    pressable: true

    Text {
        text: Icons.chevronRight
        font.family: Theme.fontFamily
        font.pointSize: Fluent.glyphSmallSize
        color: Theme.textOnSurfaceVariant
    }
}
