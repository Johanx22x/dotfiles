// Something that is on or off.

import QtQuick

SettingsItem {
    id: root

    kind: "toggle"

    property bool checked: false

    // Why it is what it is, in a line. Often empty.
    property string description: ""

    signal toggled(bool value)
}
