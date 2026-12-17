// What each of the model's tones looks like here.

pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    function of(tone: string, normal: var): color {
        switch (tone) {
        case "good":     return Theme.primary;
        case "warning":  return Theme.warning;
        case "critical": return Theme.critical;
        case "muted":    return Theme.textOnSurfaceVariant;
        default:         return normal ?? Theme.textOnSurfaceVariant;
        }
    }
}
