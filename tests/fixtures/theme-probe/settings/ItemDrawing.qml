// Which file draws which kind, and here the answer is always the same one.

import QtQuick

Loader {
    id: root

    required property var entry

    // Every kind in modules/settings/model has to be in here.
    // tests/theme-interface.py reads this list.
    readonly property var kinds: ({
        "section": "Strip",
        "group": "Strip",
        "toggle": "Strip",
        "stepper": "Strip",
        "choice": "Strip",
        "cycle": "Strip",
        "info": "Strip",
        "action": "Strip",
        "entry": "Strip",
        "note": "Strip",
        "divider": "Strip",
        "reading": "Strip",
        "buttons": "Strip",
        "pending": "Strip",
        "field": "Strip",
        "volume": "Strip",
        "key": "Strip",
        "bind": "Strip",
        "status": "Strip",
        "log": "Strip",
        "monitors": "Strip"
    })

    width: parent ? parent.width : 0
    visible: root.entry?.visible ?? false
    enabled: root.entry?.enabled ?? false

    Component.onCompleted: root.setSource(Qt.resolvedUrl(`${root.kinds[root.entry.kind]}.qml`), {
        row: root.entry
    })
}
