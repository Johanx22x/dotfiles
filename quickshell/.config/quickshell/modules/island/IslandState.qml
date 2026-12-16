// Whether something is capturing the screen, and what.
//
// The volume and the other short confirmations are in modules/osd/OsdState.qml, and
// which of several things the island shows at once is the theme's to decide.

pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    id: root

    //
    // WHO is capturing and HOW MANY are doing it comes from the compositor
    // backend, which is where the differences live: one flavor announces the
    // transition on an event socket, the other publishes the list of live
    // casts. See compositor/ for both, and for why a count beats a bool.
    //
    // What is left here is the part that belongs to this indicator.
    readonly property int captureSessions: Compositor.captureCount

    // "monitor" or "window", and which one.
    readonly property string captureOwner: Compositor.captureOwner
    readonly property string captureTarget: Compositor.captureTarget

    // A screenshot is a capture too, and the number here comes from MEASURING
    // one rather than guessing. Timestamped on Hyprland's event socket, a
    // full-desktop `grim` holds its sessions open for 500 ms -- two of them,
    // one per monitor -- so a 400 ms grace period would still have flashed
    // "Sharing DP-3" across the bar every time a screenshot was taken.
    //
    // 1200 clears that with room to spare, and costs nothing where it matters:
    // a real share lasts minutes, so starting the indicator a second late is
    // imperceptible.
    readonly property int captureGrace: 1200

    readonly property bool capturing: root.captureSettled && root.captureSessions > 0

    property bool captureSettled: false

    Timer {
        id: captureGraceTimer

        interval: root.captureGrace
        onTriggered: root.captureSettled = true
    }

    // Counting, and telling monitor from window, is the compositor's business
    // and now lives in its backend -- including the note on where those event
    // lines came from. What stays here is the GRACE PERIOD, which is a decision
    // about this indicator rather than a fact about any compositor.
    Connections {
        target: Compositor

        function onCaptureCountChanged(): void {
            if (Compositor.captureCount > 0) {
                if (!captureGraceTimer.running && !root.captureSettled)
                    captureGraceTimer.restart();
            } else {
                captureGraceTimer.stop();
                root.captureSettled = false;
            }
        }
    }
}
