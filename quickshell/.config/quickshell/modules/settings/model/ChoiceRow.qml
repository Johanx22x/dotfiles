// One of a few, all of them short enough to be seen at once.

import QtQuick

SettingsItem {
    id: root

    kind: "choice"

    // Either plain values or { label, value }.
    property var options: []
    property var value: null

    property string hint: ""

    signal chosen(var value)

    function valueOf(option: var): var {
        return option !== null && typeof option === "object" ? option.value : option;
    }

    function labelOf(option: var): string {
        return option !== null && typeof option === "object" ? option.label : String(option);
    }
}
