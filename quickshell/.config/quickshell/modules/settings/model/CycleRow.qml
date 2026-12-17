// A value stepped through one at a time, where there are too many to show.

import QtQuick

SettingsItem {
    id: root

    kind: "cycle"

    property string value: ""

    signal stepped(int delta)
}
