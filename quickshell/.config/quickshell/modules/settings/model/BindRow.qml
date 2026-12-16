// A keyboard shortcut and what it does.

import QtQuick

SettingsItem {
    id: root

    kind: "bind"
    searchable: false

    property var keys: []

    // Something said about it, such as what else answers to the same keys.
    property string note: ""
    property string tone: "normal"
}
