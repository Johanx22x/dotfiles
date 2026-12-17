// The lock screen, as the probe draws it: how many characters were typed and
// what the core says went wrong. It takes no key and checks no password, which
// is the whole point of where the seam is.

import QtQuick
import qs
import qs.modules.lock

Rectangle {
    required property var modelData

    color: "#ff00ff"

    Text {
        anchors.centerIn: parent
        text: `PROBE LOCK ${LockState.length} ${LockState.problem}`
        color: "#ffff00"
        font.family: Theme.fontFamily
        font.pixelSize: 48
    }
}
