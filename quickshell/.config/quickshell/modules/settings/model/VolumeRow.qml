// The volume of one PipeWire node, with its mute and, where there is a
// microphone or a speaker to watch, its level.

import QtQuick

SettingsItem {
    id: root

    kind: "volume"

    property var node: null

    // One application's sound rather than a device. An application needs its
    // label to be told apart; a device's is there to be searched for, and its
    // section already says it.
    property bool stream: false

    property string mutedGlyph: ""

    // Where the sound is going or coming from, for a stream.
    property string route: ""
    property string routePrefix: ""

    property real peak: 0
    property bool showMeter: false

    readonly property var audio: root.node?.audio ?? null
    readonly property bool muted: root.audio?.muted ?? false
    readonly property real volume: root.audio?.volume ?? 0

    // Past 100% is amplification, and worth telling apart.
    readonly property real maximum: 1.5
    readonly property bool loud: root.volume > 1.001

    enabled: root.node !== null

    function toggleMute(): void {
        if (root.audio)
            root.audio.muted = !root.audio.muted;
    }

    function setVolume(value: real): void {
        if (!root.audio)
            return;

        root.audio.volume = Math.max(0, Math.min(root.maximum, value));
        // Moving the slider is asking to hear it.
        if (root.muted && value > 0)
            root.audio.muted = false;
    }
}
