// The time, once for the whole shell, and how it is written: the 24-hour setting is
// answered here and not in every clock.

pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    id: root

    readonly property date now: clock.date

    // "16:42", or "04:42 PM".
    readonly property string text: Qt.formatDateTime(root.now, Config.use24Hour ? "HH:mm" : "hh:mm AP")

    SystemClock {
        id: clock

        precision: SystemClock.Minutes
    }
}
