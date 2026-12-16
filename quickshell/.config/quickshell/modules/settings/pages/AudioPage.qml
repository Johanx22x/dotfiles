// Sound: where it comes out, where it goes in, and what every running
// application is doing with it.
//
// EVERYTHING HERE COMES OFF QUICKSHELL'S PIPEWIRE BINDING. No wpctl is
// spawned, no pactl, nothing is polled: the lists move on PipeWire's own
// signals. `wpctl status` was used to check what this machine actually has --
// four sinks, four sources, a headset, a USB microphone and two capture cards
// -- and a throwaway QML probe was used to read every node the way this file
// reads them, which is where the filters below come from rather than from a
// guess about what the flags mean.
//
// WHAT THE FLAGS ARE, MEASURED. PwNodeType is a bit set: Audio=1, Video=2,
// Stream=4, Source=8, Sink=16, and the combinations this page cares about are
// AudioSink=17, AudioSource=9, AudioOutStream=21 and AudioInStream=13. The
// trap is `isSink`, which is TRUE for an application that is PLAYING sound --
// audio flows into that node -- so filtering devices on it alone puts Discord
// in the list of speakers. The type is compared whole here for that reason.
//
// WHAT THIS PAGE WILL NOT DO, and none of it is an oversight:
//
//   - Card profiles and ports. Switching a headset between its high-quality
//     stereo profile and the one with the microphone, or choosing which
//     socket on the back of the machine is live, belongs to WirePlumber and
//     is not in the binding at all. There is no honest way to draw it here.
//   - Moving a running application to another device. The route is shown on
//     every row below, because it is worth knowing; changing it means writing
//     PipeWire metadata, which the binding does not expose.
//   - Balance. This one was built, measured and then removed, and the
//     measurement is the reason: `audio.volume` reads back as the AVERAGE of
//     the channels, so panning left drags the volume percentage down with it
//     and the two controls end up fighting over one number. Setting `volume`
//     already preserves the ratio between channels -- measured: [0.8, 0.4]
//     then volume=0.5 gives [0.667, 0.333] -- so a balance set anywhere else
//     survives everything this page does. Please do not re-add it without
//     re-reading that.
//
// The last section hands all three to pavucontrol, which is in this repo's
// package list, and says which of them it is for. Same answer the network
// page gives enterprise Wi-Fi, and for the same reason: a settings window
// that pretends to a capability it does not have is worse than one that
// names the tool that has it.

pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import qs
import qs.modules.settings.model

Page {
    id: root

    title: "Sound"
    glyph: Icons.volumeHigh
    // "mic" and "mute" appear nowhere on the page as a label; they are the
    // words someone types when they want this page.
    keywords: ["sound", "audio", "volume", "output", "input", "microphone",
        "mic", "speaker", "speakers", "headphones", "headset", "mute",
        "device", "pipewire", "level"]

    // ---------------- What is on the machine ----------------
    //
    // Read once here so every binding below shares one answer, and referenced
    // through `nodeCount` so that all of them re-evaluate when a device is
    // plugged in or an application starts playing. Reading the length is the
    // only way to depend on the model itself rather than on one node in it.
    readonly property int nodeCount: Pipewire.nodes.values.length

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    // ALPHABETICAL, AND THE DEFAULT IS NOT PULLED TO THE TOP -- which is
    // where this deliberately parts company with the network page. There the
    // connected network sits first because connecting takes seconds and the
    // list has settled again by the time anything moves. Here the switch is
    // instant, so a list that re-sorted would slide a different device under
    // a pointer that has not moved yet, and the second click of a double
    // click would land on it. The default is marked, not moved.
    readonly property var sinks: {
        void root.nodeCount;
        return Pipewire.nodes.values
            .filter(n => n.type === PwNodeType.AudioSink)
            .sort((a, b) => (a.description ?? "").localeCompare(b.description ?? ""));
    }

    readonly property var sources: {
        void root.nodeCount;
        return Pipewire.nodes.values
            .filter(n => n.type === PwNodeType.AudioSource)
            .sort((a, b) => (a.description ?? "").localeCompare(b.description ?? ""));
    }

    // BY ID, WHICH IS CREATION ORDER. Anything else -- by name, by volume --
    // would reshuffle the list while a slider in it is being dragged, and the
    // delegate under the pointer would become a different application's.
    readonly property var playing: {
        void root.nodeCount;
        return Pipewire.nodes.values
            .filter(n => n.type === PwNodeType.AudioOutStream)
            .sort((a, b) => a.id - b.id);
    }

    // MINUS THIS PAGE'S OWN METERS, which is not tidying up -- it is the
    // difference between reporting the machine and reporting the act of
    // looking at it. A PwNodePeakMonitor opens a real capture stream, so the
    // two below appear in this very list the moment the page is shown: two
    // rows saying "Quickshell Peak Detect · from NZXT USB MIC", every time,
    // caused by nothing but the page being open. They tell the reader
    // precisely nothing about their own system and they make the one question
    // this list exists to answer -- what is listening to me -- harder to read.
    //
    // Matched on the name Quickshell gives the stream, because those nodes
    // carry no process id and no binary at all (measured; every other stream
    // here has both). If a future version renames it the rows come back,
    // which is a visible failure rather than a silent one.
    //
    // Scoped to capture streams on purpose. If this shell ever PLAYS a sound
    // of its own, that belongs in the list above like anything else.
    readonly property var recording: {
        void root.nodeCount;
        return Pipewire.nodes.values
            .filter(n => n.type === PwNodeType.AudioInStream
                && n.properties?.["application.name"] !== "Quickshell Peak Detect")
            .sort((a, b) => a.id - b.id);
    }

    // NOT OPTIONAL, and not gated on the page being visible either. PipeWire
    // binds objects lazily: without something declaring an interest, a node's
    // `audio` data is never populated and every volume on this page reads
    // zero. Tracking is passive -- it subscribes, it does not open a stream
    // -- which is why it can be left on while the peak monitors below cannot.
    PwObjectTracker {
        objects: Pipewire.nodes.values
    }

    // ---------------- The meters ----------------
    //
    // THESE ARE GATED, and it is the one thing on this page that has to be.
    // A peak monitor opens a real capture stream on the node: on the input
    // that means this shell is recording from the microphone, which would
    // show up as such to anything watching and would keep the device busy
    // forever.
    //
    // `root.onScreen` folds in the window being open, which is the half that
    // matters: gated on the page being the selected one alone, this shell kept
    // recording from the microphone with nothing on screen. Measured by counting
    // the streams with `pw-dump | grep -c "Quickshell Peak Detect"`.
    PwNodePeakMonitor {
        id: outputPeak

        node: root.sink
        enabled: root.onScreen
    }

    PwNodePeakMonitor {
        id: inputPeak

        node: root.source
        enabled: root.onScreen
    }

    // Leaving the page is a "never mind" for a key being chosen. Otherwise the row
    // goes on listening from a page nobody can see, and the next key typed
    // becomes the push-to-talk key.
    onOnScreenChanged: {
        if (!root.onScreen)
            talkKey.cancel();
    }

    // ---------------- Naming an application ----------------
    //
    // NO SINGLE PROPERTY IS RIGHT, which the probe made obvious: Discord's
    // playback node calls itself "WEBRTC VoiceEngine" and the recorder's
    // calls itself "gsr-default_output", while `application.process.binary`
    // holds "Discord" and "gpu-screen-recorder" for the same two. Zen is the
    // other way round -- binary "zen-bin", application.name "Zen" -- but the
    // binary still wins after the suffix comes off.
    //
    // So: the binary, minus a "-bin" that is an implementation detail of how
    // the program was packaged, and the node's own name for the ones that
    // have no binary at all (cava).
    function streamName(node: var): string {
        const props = node?.properties ?? ({});
        const binary = (props["application.process.binary"] ?? "").replace(/-bin$/, "");
        const name = binary || props["application.name"] || node?.name || "";

        // ONE LOWERCASE WORD GETS A CAPITAL AND NOTHING ELSE DOES. "cava"
        // becomes "Cava" and "zen" becomes "Zen", which is what those
        // programs call themselves; "gpu-screen-recorder" is left alone,
        // because every way of title-casing it makes it harder to recognise
        // rather than easier. A command name is not a proper noun and only
        // looks like one when it is a single word.
        return /^[a-z0-9]+$/.test(name)
            ? name.charAt(0).toUpperCase() + name.slice(1)
            : name;
    }

    // The device -- or the other application -- at the far end of a stream.
    //
    // OFF THE GLOBAL LINK MODEL AND NOT off a PwNodeLinkTracker per row,
    // which was the first attempt and reported nothing at all: measured, a
    // tracker bound to each stream returned zero link groups while
    // Pipewire.linkGroups held all eight of them. Reading `.values` inside
    // the binding is what makes this re-evaluate when a stream is rerouted.
    //
    // A DEVICE IS PREFERRED OVER ANOTHER STREAM, because a node can be at the
    // end of several links at once: Zen is linked both to the headset and to
    // Discord's game capture, and "to G435 Wireless Gaming Headset" is the
    // answer to where the sound is going. When there is no device on the
    // other side -- Discord capturing Zen -- naming the other application is
    // still the truth and still worth saying.
    function peerOf(node: var): var {
        if (!node)
            return null;

        let fallback = null;

        for (const group of Pipewire.linkGroups.values) {
            const other = group.source === node ? group.target
                : group.target === node ? group.source
                : null;

            if (!other)
                continue;
            if (!other.isStream)
                return other;
            if (!fallback)
                fallback = other;
        }

        return fallback;
    }

    function peerLabel(node: var): string {
        const peer = root.peerOf(node);
        if (!peer)
            return "";

        return peer.isStream ? root.streamName(peer)
            : (peer.description || peer.name || "");
    }

    // ---------------- Output ----------------
    Section {
        glyph: Icons.volumeHigh
        title: "Output"

        VolumeRow {
            label: "Output volume"
            node: root.sink
            glyph: Icons.outputGlyph(`${root.sink?.name ?? ""} ${root.sink?.description ?? ""}`,
                root.sink?.audio?.muted ?? false, root.sink?.audio?.volume ?? 0)
            peak: outputPeak.peak
            showMeter: true
        }

        Divider {}

        Note {
            visible: root.sinks.length === 0

            text: "No output devices."
        }

        // NOT A `long` LIST, unlike the networks. The air can carry twenty access
        // points; a machine has the sound cards that are plugged into it. A cap
        // that never bites only costs something: a second scroll surface under
        // the pointer.
        Repeat {
            model: root.sinks

            ListRow {
                id: output

                required property var modelData

                // `description` and not `nickname`, because it is the string
                // wpctl and pavucontrol both print -- a settings window that
                // renames the devices disagrees with every other tool on the
                // machine the moment something goes wrong.
                label: output.modelData?.description ?? ""
                glyph: Icons.outputGlyph(`${output.modelData?.name ?? ""} ${output.modelData?.description ?? ""}`,
                    false, 1)
                selected: output.modelData === root.sink

                // Says what this row IS, or what a click would do to it.
                mark: "default"
                hoverMark: "use"

                // WORTH ITS OWN MARK, and this machine is the argument: two of
                // its four outputs sit at zero and muted. Switching to one of
                // them and hearing nothing is a minute of thinking the change
                // failed, and the row knew all along.
                markGlyph: (output.modelData?.audio?.muted ?? false) ? Icons.volumeMuted : ""

                // Verified against a live machine rather than assumed: writing
                // this property moved the default off the headset and onto HDMI,
                // and putting the old node back moved it home again.
                onChosen: Pipewire.preferredDefaultAudioSink = output.modelData
            }
        }
    }

    // ---------------- Input ----------------
    Section {
        glyph: Icons.microphone
        title: "Input"

        VolumeRow {
            label: "Input volume"
            node: root.source
            glyph: (root.source?.audio?.muted ?? false) ? Icons.microphoneOff : Icons.microphone
            peak: inputPeak.peak
            showMeter: true
        }

        // Here and not on the output, where a moving meter needs no caption --
        // music is playing and there it is. An input meter is read the other way
        // round: you make a noise on purpose to find out whether the machine can
        // hear it, and the instruction is the whole point of the control.
        Note {
            text: "Say something — the bar moves if the microphone is hearing it."
        }

        Divider {}

        Note {
            visible: root.sources.length === 0

            text: "No input devices."
        }

        Repeat {
            model: root.sources

            ListRow {
                id: input

                required property var modelData

                label: input.modelData?.description ?? ""
                glyph: Icons.microphone
                selected: input.modelData === root.source

                mark: "default"
                hoverMark: "use"
                markGlyph: (input.modelData?.audio?.muted ?? false) ? Icons.volumeMuted : ""

                onChosen: Pipewire.preferredDefaultAudioSource = input.modelData
            }
        }
    }

    // ---------------- Push to talk ----------------
    Section {
        visible: Compositor.can("pushToTalk")
        glyph: Icons.microphone
        title: "Push to talk"

        ToggleRow {
            glyph: Config.pushToTalk ? Icons.microphoneOff : Icons.microphone
            label: "Hold a key to talk"
            checked: Config.pushToTalk
            // Through the tweak store, which writes the compositor binds
            // and reloads them. The switch does not touch the microphone
            // itself -- Microphone.qml watches this value and closes it.
            onToggled: value => Config.setTweak("ptt", value ? "1" : "0")
        }

        // A modifier is refused: the bind is written with ignore_mods, so a bind
        // ON one would ask the compositor to match what it was told to ignore.
        KeyRow {
            id: talkKey

            glyph: Icons.keyboard
            label: "Push-to-talk key"
            keyName: Config.pushToTalkKey
            onPicked: keysym => Config.setTweak("ptt-key", keysym)
        }
    }

    // ---------------- Playing ----------------
    Section {
        glyph: Icons.music
        title: "Playing"

        Note {
            visible: root.playing.length === 0

            text: "Nothing is playing."
        }

        Repeat {
            model: root.playing

            VolumeRow {
                id: player

                required property var modelData

                stream: true
                node: player.modelData
                label: root.streamName(player.modelData)
                route: root.peerLabel(player.modelData)
                routePrefix: "to"
                glyph: Icons.volumeHigh
                mutedGlyph: Icons.volumeMuted
            }
        }
    }

    // ---------------- Recording ----------------
    //
    // THE ONE SECTION HERE THAT IS NOT ABOUT VOLUME. Muting an application's
    // capture without muting the microphone itself is a real thing to want,
    // and it is the smaller half of why this list exists -- the other half is
    // that "what is listening to me right now, and to what" is a question a
    // desktop should be able to answer in one place. Every row names the
    // device it is capturing from, so a stream reading the speakers is
    // visibly not a stream reading the microphone.
    Section {
        glyph: Icons.record
        title: "Recording"

        Note {
            visible: root.recording.length === 0

            text: "Nothing is recording."
        }

        Repeat {
            model: root.recording

            VolumeRow {
                id: recorder

                required property var modelData

                stream: true
                node: recorder.modelData
                label: root.streamName(recorder.modelData)
                route: root.peerLabel(recorder.modelData)
                routePrefix: "from"
                glyph: Icons.microphone
                mutedGlyph: Icons.microphoneOff
            }
        }
    }

    // ---------------- What lives elsewhere ----------------
    Section {
        glyph: Icons.tune
        title: "Beyond this page"

        ActionRow {
            glyph: Icons.tune
            label: "Profiles, ports and per-application routing"
            description: "Switching a headset between stereo and its "
                + "microphone profile, choosing which socket is live, and "
                + "moving a running application to another device. None of "
                + "the three is in the shell's reach — see the note at the "
                + "top of this page — and all three are in pavucontrol."
            actionText: "Open"

            onTriggered: Quickshell.execDetached(["pavucontrol"])
        }
    }
}
