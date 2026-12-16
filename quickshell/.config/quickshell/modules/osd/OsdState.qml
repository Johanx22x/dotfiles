// The last thing worth confirming on screen for a moment: the volume, the brightness,
// do not disturb, a replay that was saved.
//
// It notices by itself, so a theme that wants to show it draws `kind` while it is not
// "", and one that does not has nothing to leave out.

pragma Singleton

import Quickshell
import QtQuick
import qs
import qs.modules.notifications

Singleton {
    id: root

    readonly property bool armed: true

    // "volume", "brightness", "dnd", "replay", or "" when there is nothing to say.
    property string kind: ""

    // For the volume and the brightness, 0 to 100 and past it when the output is
    // amplified.
    property int value: 0
    property bool muted: false

    readonly property string glyph: {
        switch (root.kind) {
        case "brightness": return Icons.brightness;
        case "volume":     return Icons.volumeGlyph(root.value / 100, root.muted);
        case "dnd":        return NotificationState.dnd ? Icons.bellOff : Icons.bell;
        case "replay":     return Icons.replay;
        default:           return "";
        }
    }

    // Long enough to read two words, short enough not to be in the way.
    readonly property int duration: 2000

    function flash(kind: string, value: int, muted: bool): void {
        root.value = value;
        root.muted = muted;
        root.kind = kind;
        expiry.restart();
    }

    Timer {
        id: expiry

        interval: root.duration
        onTriggered: root.kind = ""
    }

    // Everything announces the value it starts with, and none of that is somebody
    // turning a knob.
    property bool settled: false

    Timer {
        interval: 1000
        running: true
        onTriggered: root.settled = true
    }

    // On the output itself and not on Volume's reading of it: switching to another
    // output changes the reading and is not a change of volume.
    Connections {
        target: Volume.audio
        enabled: root.settled

        function onVolumeChanged(): void {
            root.flash("volume", Volume.percent, Volume.muted);
        }

        function onMutedChanged(): void {
            root.flash("volume", Volume.percent, Volume.muted);
        }
    }

    Connections {
        target: Brightness
        enabled: root.settled

        function onPercentChanged(): void {
            if (Brightness.present)
                root.flash("brightness", Brightness.percent, false);
        }
    }

    Connections {
        target: NotificationState
        enabled: root.settled

        function onDndChanged(): void {
            root.flash("dnd", 0, false);
        }
    }
}
