// The answer a page opens with, large, and the button that asks again.

import QtQuick

SettingsItem {
    id: root

    kind: "status"

    property string title: ""
    property string tone: "normal"

    // [{ text, tone }], most important first.
    property var lines: []

    // What is shown is being worked out again.
    property bool busy: false

    property string actionText: ""
    property string actionGlyph: ""
    property bool actionEnabled: true

    signal triggered
}
