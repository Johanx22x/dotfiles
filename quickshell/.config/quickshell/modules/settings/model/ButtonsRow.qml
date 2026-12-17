// A line of buttons, with or without something said beside them.

import QtQuick

SettingsItem {
    id: root

    kind: "buttons"

    property string text: ""
    property string tone: "normal"

    // [{ id, text, glyph, filled, enabled }]. `filled` is the one that matters most.
    property var buttons: []

    signal pressed(string id)
}
