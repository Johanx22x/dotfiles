// One item of the settings model, drawn by the file for its kind.
//
// The rows are loaded by name and not written out as components, because a
// section draws items and a group inside it draws more of them.

import QtQuick

Loader {
    id: root

    required property var entry

    // Every kind in modules/settings/model has to be in here.
    // tests/theme-interface.py reads this list.
    readonly property var kinds: ({
        "section": "Section",
        "group": "Group",
        "toggle": "ToggleRow",
        "stepper": "StepperRow",
        "choice": "ChoiceRow",
        "cycle": "CycleRow",
        "info": "InfoRow",
        "action": "ActionRow",
        "entry": "ListRow",
        "note": "Note",
        "divider": "Divider",
        "reading": "Reading",
        "buttons": "ButtonsRow",
        "pending": "PendingRow",
        "field": "FieldRow",
        "volume": "VolumeRow",
        "key": "KeyRow",
        "bind": "BindRow",
        "status": "StatusCard",
        "log": "LogView",
        "monitors": "MonitorMap"
    })

    width: parent ? parent.width : 0
    visible: root.entry?.visible ?? false
    enabled: root.entry?.enabled ?? false

    Component.onCompleted: root.setSource(Qt.resolvedUrl(`${root.kinds[root.entry.kind]}.qml`), {
        row: root.entry
    })
}
