// A page of the settings, and everything it knows.
//
// It may hold a Process, a Timer or a Binding beside its sections; only the items
// are drawn. Nothing here is on screen until a theme draws it, so work that costs
// something belongs in onOnScreenChanged and not in Component.onCompleted.

import QtQuick
import qs.modules.settings
import "items.js" as Items

QtObject {
    id: root

    property string title: ""
    property string glyph: ""

    // Words somebody might search for that are not written on the page.
    property var keywords: []

    // False for a page the compositor cannot back. It is left out of the list.
    property bool available: true

    // Position in the list. Set by SettingsModel, -1 when it is not in it.
    property int index: -1

    // Somebody can see it: the window is open, on this page, and not searching.
    readonly property bool onScreen: SettingsState.isOpen && root.index >= 0
        && SettingsState.currentPage === root.index && !SettingsState.searching

    default property list<QtObject> content
    readonly property var items: Items.flat(root.content)
}
