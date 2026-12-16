// A whole number between two ends.

import QtQuick

SettingsItem {
    id: root

    kind: "stepper"

    property int value: 0
    property int from: 0
    property int to: 100
    property int step: 1
    property string suffix: ""

    // What to show in place of the number and its suffix, where it stands for
    // something else.
    property string display: ""
    readonly property string shown: root.display !== "" ? root.display
        : `${root.value}${root.suffix}`

    // The longer explanation, for wherever the theme keeps those.
    property string hint: ""

    signal moved(int value)

    function nudge(delta: int): void {
        const next = Math.max(root.from, Math.min(root.to, root.value + delta));
        if (next !== root.value)
            root.moved(next);
    }
}
