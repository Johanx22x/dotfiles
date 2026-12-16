// One item of a page, drawn by the file its kind names, and where it stands.
//
// By URL and not as a type: a group holds items, and some of those are groups.

import QtQuick

Loader {
    id: root

    required property var entry

    // Inside a Group, which is already a card, and how far in its text starts.
    property bool nested: false
    property real indent: 0

    // The kinds drawn just before and after this one, empty at either end.
    property string before: ""
    property string after: ""

    // Every kind in modules/settings/model has to be in here.
    // tests/theme-interface.py reads this list.
    readonly property var kinds: ({
        "section": "Section",
        "group": "Group",
        "note": "Note",
        "divider": "Divider",
        "info": "InfoRow",
        "reading": "Reading",
        "status": "StatusCard",
        "toggle": "ToggleRow",
        "stepper": "StepperRow",
        "cycle": "CycleRow",
        "choice": "ChoiceRow",
        "field": "FieldRow",
        "key": "KeyRow",
        "volume": "VolumeRow",
        "action": "ActionRow",
        "buttons": "ButtonsRow",
        "pending": "PendingRow",
        "entry": "ListRow",
        "bind": "BindRow",
        "log": "LogView",
        "monitors": "MonitorMap"
    })

    width: parent ? parent.width : 0
    visible: root.entry?.visible ?? false
    enabled: root.entry?.enabled ?? false

    Component.onCompleted: {
        const file = Qt.resolvedUrl(`${root.kinds[root.entry.kind]}.qml`);
        root.setSource(file, { row: root.entry, place: root });
    }
}
