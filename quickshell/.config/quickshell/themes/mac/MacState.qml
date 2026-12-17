pragma Singleton

import Quickshell
import QtQuick
import qs.modules
import qs.modules.island
import qs.modules.recorder

// What the surfaces of this theme tell each other and the core has no reason to
// know: which page the control centre opens on, and what the notch should say.
Singleton {
    id: root

    // ---------------- The control centre ------------------------------------

    property string page: "main"

    function openControls(screen: string, page: string): void {
        const same = Panels.isOn("dashboard", screen) && root.page === page;
        root.page = page;
        if (same)
            Panels.close();
        else
            Panels.openOn("dashboard", screen);
    }

    // However it was closed, the next time starts at the front page.
    Connections {
        target: Panels

        function onOpenChanged(): void {
            if (Panels.open !== "dashboard")
                root.page = "main";
        }
    }

    // ---------------- Messages in the notch ---------------------------------

    signal said(string symbol, string text)

    function say(symbol: string, text: string): void {
        root.said(symbol, text);
    }

    // ---------------- Capture -----------------------------------------------

    property string target: "display"
    property bool waits: false
    property int waiting: 0

    // Sharing is somebody else watching. The recorder is a capture too, and the
    // notch already has a state for it.
    readonly property bool sharing: IslandState.capturing && !RecorderState.recording

    property real recordingSince: 0
    property int recordingFor: 0

    Connections {
        target: RecorderState

        function onRecordingChanged(): void {
            root.recordingFor = 0;
            root.recordingSince = Date.now();
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: RecorderState.recording
        onTriggered: root.recordingFor = Math.floor((Date.now() - root.recordingSince) / 1000)
    }

    function record(target: string): void {
        root.target = target;
        Panels.close();
        if (root.waits) {
            root.waiting = 3;
            countdown.restart();
            root.say("display", "Recording in 3");
            return;
        }
        RecorderState.startDelayed(target);
    }

    Timer {
        id: countdown

        interval: 1000
        repeat: true
        onTriggered: {
            root.waiting -= 1;
            if (root.waiting > 0) {
                root.say("display", `Recording in ${root.waiting}`);
                return;
            }
            countdown.stop();
            RecorderState.startDelayed(root.target);
        }
    }

    // The panel is a window and would be in the picture, so it goes first.
    function screenshot(): void {
        Panels.close();
        Quickshell.execDetached(["sh", "-c", "sleep 0.3; exec desktop-screenshot copy"]);
    }

    function saveReplay(): void {
        if (ReplayState.armed)
            ReplayState.save();
        else
            root.say("replay", "The last seconds are not kept");
    }
}
