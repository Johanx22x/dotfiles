// Whether the wallpaper changes by itself, how often, and when it next will.
//
// TWO SURFACES ASK THIS: the Wallpaper page of the settings and the carousel's
// own settings. It lived in the page until the carousel wanted the same switch,
// and two copies of the reading below would have been two answers to one
// question the first time either was changed.
//
// NOTHING HERE IS STORED. The setting is a systemd drop-in written by
// `wallpaper-interval`, the interval the stepper shows is Config's reading of
// the state file that script writes, and the next change is systemd's. This
// only asks and relays.
//
// NO POLLING. Whoever draws it calls probe() when it comes on screen and when
// the wallpaper changes; a timer here would be spawning processes for surfaces
// that are closed nearly all the time.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs

Singleton {
    id: root

    // THE SWITCH IS A READING OF THE SETTING. What `wallpaper-interval show`
    // says, not what was clicked: the click starts a process, the process
    // finishes, and only then is the state read again. So a call that did not
    // work leaves the switch where it was.
    property bool rotating: false

    // A Date, or null when systemd has no next elapse for the unit.
    property var nextChange: null

    // The values worth offering, in minutes. Not evenly spaced: the difference
    // between 5 and 10 minutes is a different desktop, between 700 and 705 it
    // is nothing, so a stepper walks this list and not the minutes.
    readonly property var intervals: [5, 10, 15, 30, 45, 60, 90, 120, 180, 360, 720, 1440]

    // THE NEAREST ONE, not an exact match. `wallpaper-interval` accepts any
    // number of minutes between 5 and 10080, so a value typed into a terminal
    // has no index of its own; snapping keeps the stepper on a real position.
    readonly property int intervalIndex: {
        let best = 0;
        let distance = Infinity;
        for (let i = 0; i < root.intervals.length; i++) {
            const gap = Math.abs(root.intervals[i] - Config.wallpaperInterval);
            if (gap < distance) {
                distance = gap;
                best = i;
            }
        }
        return best;
    }

    readonly property string intervalText: root.intervalLabel(root.intervals[root.intervalIndex])

    // "around", because the unit asks for AccuracySec=30s: systemd may slide
    // the moment to batch it with other timers. The clock follows the bar's.
    readonly property string nextText: {
        if (!root.rotating || !root.nextChange)
            return "";
        const format = Config.use24Hour ? "HH:mm" : "h:mm AP";
        return `Next change around ${Qt.formatDateTime(root.nextChange, format)}.`;
    }

    // Minutes below an hour, hours above it, and a day at the top: "1440 min"
    // is arithmetic somebody has to do.
    function intervalLabel(minutes: int): string {
        if (minutes < 60)
            return `${minutes} min`;
        if (minutes === 1440)
            return "1 day";
        const hours = Math.floor(minutes / 60);
        const rest = minutes % 60;
        return rest === 0 ? `${hours} h` : `${hours} h ${rest}`;
    }

    function probe(): void {
        modeProbe.running = true;
        nextProbe.running = true;
    }

    // NOTHING HERE TOUCHES UNIT STATE. `systemctl --user disable` once deleted
    // the unit itself, because stow's link in ~/.config/systemd/user counts as
    // a manually created symlink to it. Both directions go through
    // `wallpaper-interval`, which owns only its drop-in; off is a schedule the
    // timer never reaches, on is an interval. The script's header has the
    // systemd evidence.
    //
    // ON SENDS THE INTERVAL, because the script has no `on`: setting an
    // interval is what turns rotation on, and the one the stepper has been
    // showing while greyed out is the one that takes effect.
    function setRotation(on: bool): void {
        switcher.command = ["wallpaper-interval", on ? String(Config.wallpaperInterval) : "off"];
        switcher.running = true;
    }

    // One position along `intervals`, shorter for a negative step.
    function step(delta: int): void {
        const index = Math.max(0, Math.min(root.intervals.length - 1, root.intervalIndex + delta));
        if (index !== root.intervalIndex)
            Config.setWallpaperInterval(root.intervals[index]);
    }

    Process {
        id: switcher

        // Whatever the script did or refused to do, the answer comes from
        // asking it again rather than from assuming the call worked.
        onExited: root.probe()
    }

    // ASKING THE SCRIPT AND NOT systemd. `systemctl is-active` answers `active`
    // in both states: an off timer is a healthy timer whose next elapse is
    // never. Only the drop-in tells them apart, and the script reads it.
    Process {
        id: modeProbe

        command: ["wallpaper-interval", "show"]

        stdout: StdioCollector {
            onStreamFinished: root.rotating = text.trim() !== "off"
        }
    }

    // --output=json, because `next` then comes as microseconds since the epoch
    // and there is nothing locale-dependent to parse. `show -p
    // NextElapseUSecRealtime` is empty for a monotonic timer like this one.
    // Measured at ~4 ms.
    Process {
        id: nextProbe

        command: ["systemctl", "--user", "list-timers", "--output=json", "wallpaper-rotate.timer"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    // TWO SHAPES MEAN "NO NEXT CHANGE": a timer that is not
                    // running is not listed, and an off one is listed with
                    // `next` null. `null > 0` is false, so one test covers both.
                    const rows = JSON.parse(text || "[]");
                    const next = rows.length > 0 ? rows[0].next : 0;
                    root.nextChange = next > 0 ? new Date(next / 1000) : null;
                } catch (e) {
                    console.warn("WallpaperRotation: could not read list-timers --", e.message);
                    root.nextChange = null;
                }
            }
        }
    }
}
