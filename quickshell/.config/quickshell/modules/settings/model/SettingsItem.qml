// One thing a settings page says or asks, with nothing about how it looks.
//
// THE SETTINGS ARE A MODEL AND THE THEME DRAWS IT. A page is a Page holding
// Sections holding these; the theme's settings/Settings.qml walks them and picks
// a drawing by `kind`. There is no default one: a theme that does not know a kind
// is caught by tests/theme-interface.py rather than at runtime.
//
// Every file in this directory is one kind, and its properties are everything a
// drawing is told. A theme may lay them out, group them or leave a glyph out as
// it likes; what a control does when it is used is decided here.

import QtQuick

QtObject {
    // What to draw it as. Set by each type and never by a page.
    property string kind: ""

    property bool visible: true
    property bool enabled: true

    property string glyph: ""
    property string label: ""

    // False for what is a list of the machine's things and not a setting: the
    // sound cards, or every layout xkb knows. The search leaves those out, or
    // they would bury every other answer.
    property bool searchable: true
}
