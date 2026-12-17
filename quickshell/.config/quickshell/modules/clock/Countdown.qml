pragma Singleton

import Quickshell
import QtQuick

// One countdown for the whole desktop: the panel that sets it, the notch that
// shows it and the widget that repeats it all read this.
//
// IT COUNTS TO A MOMENT AND NOT DOWN FROM A NUMBER. A timer that takes one off
// every tick drifts by however late each tick was, and stops while the machine
// sleeps. The tick here only refreshes the display.
Singleton {
    id: root

    readonly property bool armed: true

    property int total: 25 * 60
    property bool active: false
    property bool running: false
    property real until: 0
    property int left: root.total

    readonly property real fraction: root.total > 0 ? root.left / root.total : 0
    readonly property string text: root.format(root.left)

    function format(seconds: int): string {
        const s = Math.max(0, seconds);
        const tail = `${String(Math.floor(s / 60) % 60).padStart(2, "0")}:${String(s % 60).padStart(2, "0")}`;
        return s >= 3600 ? `${Math.floor(s / 3600)}:${tail}` : tail;
    }

    function set(minutes: int): void {
        root.total = Math.max(1, minutes) * 60;
        root.left = root.total;
        if (root.running)
            root.until = Date.now() + root.left * 1000;
    }

    function start(): void {
        if (root.left <= 0)
            root.left = root.total;
        root.until = Date.now() + root.left * 1000;
        root.active = true;
        root.running = true;
    }

    function pause(): void {
        root.refresh();
        root.running = false;
    }

    function toggle(): void {
        if (root.running)
            root.pause();
        else
            root.start();
    }

    function cancel(): void {
        root.running = false;
        root.active = false;
        root.left = root.total;
    }

    function refresh(): void {
        root.left = Math.max(0, Math.ceil((root.until - Date.now()) / 1000));
    }

    Timer {
        interval: 250
        repeat: true
        running: root.running
        onTriggered: {
            root.refresh();
            if (root.left > 0)
                return;
            const minutes = Math.round(root.total / 60);
            root.cancel();
            Quickshell.execDetached(["notify-send", "--app-name=Timer", "Time is up",
                minutes === 1 ? "The minute is over." : `The ${minutes} minutes are over.`]);
        }
    }
}
