// What colour each of the model's tones is here.
//
// Windows says "good" in green, and no colour scheme of this desktop has one, so
// it is the accent.

pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    readonly property var inks: ({
        "good": Theme.primary,
        "warning": Theme.warning,
        "critical": Theme.critical,
        "muted": Theme.textOnSurfaceVariant
    })

    function of(tone: string, ordinary: color): color {
        return inks[tone] ?? ordinary;
    }
}
