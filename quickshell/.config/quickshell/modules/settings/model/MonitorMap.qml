// Where the screens sit relative to each other, to be dragged about.
//
// Everything here is in the compositor's own logical pixels. The theme decides
// the scale it is drawn at, and passes its idea of "close enough to snap" to
// moveTo() in the same units.

import QtQuick

SettingsItem {
    id: root

    kind: "monitors"

    // [{ name, x, y, width, height, focused, moved }]
    property var screens: []

    signal moveRequested(string name, real x, real y, real snap)
    signal dropped

    function moveTo(name: string, x: real, y: real, snap: real): void {
        if (root.enabled)
            root.moveRequested(name, x, y, snap);
    }

    function drop(): void {
        root.dropped();
    }
}
