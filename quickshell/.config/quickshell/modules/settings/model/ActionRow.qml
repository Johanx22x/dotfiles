// A sentence and the one button that goes with it.

import QtQuick

SettingsItem {
    id: root

    kind: "action"

    property string description: ""

    property string actionText: ""
    property string actionGlyph: ""
    property bool actionEnabled: true

    signal triggered
}
