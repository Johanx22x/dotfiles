// A paragraph.
//
// TONES, here and wherever an item has one: "normal", "muted", "good",
// "warning", "critical". Which colour each of them is belongs to the theme.

import QtQuick

SettingsItem {
    id: root

    kind: "note"

    property string text: ""
    property string tone: "normal"
}
