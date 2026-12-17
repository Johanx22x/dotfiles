// What the island is currently about, and who gets to say so.
//
// THE ONE RULE: the island shows ONE thing. The moment it shows two, it stops
// being an island and becomes another row of the bar -- which is the thing the
// centre of the bar was cleared out to avoid. So there is an arbiter, and this
// is it.
//
// THE LADDER, highest first:
//
//   1. Acknowledgement  volume and brightness, and whatever joins them later
//                       (mic mute, capture taken). These are answers to
//                       something the user JUST did: they appear, they
//                       confirm, and they get out of the way after
//                       `ackDuration`. This is the whole reason Volume no
//                       longer has a permanent seat on the right of the bar
//                       -- a number that matters for two seconds does not
//                       deserve one.
//   2. Activity         a thing that is ongoing and unattended. Screen
//                       capture is the first occupant: something is watching
//                       this screen and you should not have to remember it.
//                       Recording and transfers join here later.
//   3. Media            what is playing. Lasts as long as a player exists.
//   4. Idle             the minimal capsule. What is on screen 95% of the
//                       time, and deliberately almost nothing: the island
//                       reads as "something happened" only if its resting
//                       state is quiet.
//
// Only level 1 lives here, because only level 1 is a PUSH -- something fires
// and the island has to react within the second. Media and idle are pulled:
// Island.qml derives them from services it already watches, and asking those
// to also report into a singleton would be two sources of truth for one
// screen. `mode` in Island.qml is where the ladder is actually applied.

pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    id: root

    // ---------------- Level 2: screen capture ----------------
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

    // How long an acknowledgement holds the island before it falls back down
    // the ladder. Long enough to read a two-digit number and short enough that
    // nudging the volume wheel repeatedly feels continuous rather than queued.
    readonly property int ackDuration: 2000

    // "" when nothing is being acknowledged. A string rather than a bool
    // because brightness turned out to be exactly that -- the same mechanism
    // with a different glyph -- and mic mute is the next one.
    property string ack: ""

    // Payload of the current acknowledgement. Deliberately untyped and shared:
    // one acknowledgement is on screen at a time, so one set of fields is
    // enough, and a per-kind object would only add a lookup.
    property int ackValue: 0
    property bool ackMuted: false

    // A saved replay clip. It is an ACKNOWLEDGEMENT and not a rung: the clip
    // is already written by the time this is called, so there is nothing to
    // control and nothing to keep watching -- only the fact that pressing the
    // key did something, which is exactly what this rung of the ladder is for.
    function flashReplay(): void {
        root.ack = "replay";
        expiry.restart();
    }

    // The mute going on or off. It carries NO payload, unlike the two below:
    // whether do not disturb is on is NotificationState's to say and it says
    // it on every frame, so a copy taken at the moment of the flash would be a
    // second answer that could only ever be the same one or wrong. `ack` says
    // WHICH acknowledgement is up; the row in Island.qml reads the state
    // itself. That is also why there is no `flashDnd(on)` -- a caller that had
    // to be told the new value would be a caller that could get it wrong.
    //
    // WHY IT EXISTS AT ALL: the mute has four doors -- the bell's right click,
    // the switch in the notification panel, SUPER + N, and the `dnd` IPC
    // target -- and two of them change a global mode with nothing on screen
    // moving where the pointer or the eye happens to be. The bell's own header
    // has the long version.
    function flashDnd(): void {
        root.ack = "dnd";
        expiry.restart();
    }

    function flashVolume(value: int, muted: bool): void {
        root.ackValue = value;
        root.ackMuted = muted;
        root.ack = "volume";
        // restart() and not start(): turning the wheel five notches should
        // leave the island up for two seconds after the LAST notch, not after
        // the first.
        expiry.restart();
    }

    // The backlight, and the second occupant of this rung -- the header of
    // this file named it as one before it existed. It is the same mechanism as
    // the volume with a different glyph, which is what `ack` is a string for.
    //
    // NO MUTED FLAG, and the one line that clears it is the whole difference
    // between the two. A backlight has no off: the floor is five percent
    // because zero is a black screen with nothing lit to find the keys by. So
    // `ackMuted` is reset rather than passed, or a brightness acknowledgement
    // raised while the speakers happen to be muted would draw itself in the
    // outline colour and read "off" -- one payload shared by every kind on
    // this rung is what makes that possible, and clearing what does not apply
    // is the price of it.
    function flashBrightness(value: int): void {
        root.ackValue = value;
        root.ackMuted = false;
        root.ack = "brightness";
        // restart(), for the reason above it: holding the key down should
        // leave the island up for two seconds after the last repeat.
        expiry.restart();
    }

    Timer {
        id: expiry

        interval: root.ackDuration
        onTriggered: root.ack = ""
    }
}
