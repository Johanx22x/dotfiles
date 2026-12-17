// One entry of a list: a device, a network, a theme, a package.

import QtQuick

SettingsItem {
    id: root

    kind: "entry"

    // Usually one of the things a machine has. The lists whose entries are choices of
    // this desktop, such as the themes, say otherwise.
    searchable: false

    property string detail: ""

    // A word in front of it, and what that word means: see Tone in Note.qml.
    property string badge: ""
    property string badgeTone: "normal"

    // What it says at the far end, and what it offers while the pointer is on it.
    property string mark: ""
    property string hoverMark: ""
    property string markGlyph: ""

    // A second reading beside the label, such as a battery level, and its tone.
    property string reading: ""
    property string readingTone: "normal"

    // A glyph after the label, such as the padlock of a closed network.
    property string labelGlyph: ""

    // Keycaps at the far end.
    property var keys: []

    // Smaller actions of its own: [{ id, text, glyph, danger }].
    property var buttons: []

    property bool selected: false
    property bool busy: false
    property bool compact: false
    property bool interactive: true

    signal chosen
    signal pressed(string id)
}
