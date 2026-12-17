// A change that undoes itself unless somebody says to keep it.

import QtQuick

SettingsItem {
    id: root

    kind: "pending"

    property string question: ""
    property int seconds: 0

    signal kept
    signal reverted
}
