// One item of a page: picks the file that draws its kind and tells it where it stands.

import QtQuick

Loader {
    id: root

    required property var entry

    // Outside any section, how far in it starts, and the kind of the one above it.
    property bool alone: false
    property real indent: 0
    property string before: ""

    function fileFor(kind: string): string {
        return drawings[kind] + ".qml";
    }

    readonly property var drawings: ({
        "action": "ActionRow",
        "bind": "BindRow",
        "buttons": "ButtonsRow",
        "choice": "ChoiceRow",
        "cycle": "CycleRow",
        "divider": "Divider",
        "entry": "ListRow",
        "field": "FieldRow",
        "group": "Group",
        "info": "InfoRow",
        "key": "KeyRow",
        "log": "LogView",
        "monitors": "MonitorMap",
        "note": "Note",
        "pending": "PendingRow",
        "reading": "Reading",
        "section": "Section",
        "status": "StatusCard",
        "stepper": "StepperRow",
        "toggle": "ToggleRow",
        "volume": "VolumeRow"
    })

    width: parent?.width ?? 0
    visible: root.entry?.visible ?? false
    enabled: root.entry?.enabled ?? false

    Component.onCompleted: root.setSource(Qt.resolvedUrl(root.fileFor(root.entry.kind)), {
        row: root.entry,
        place: root
    })
}
