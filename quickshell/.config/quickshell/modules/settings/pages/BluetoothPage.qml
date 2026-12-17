// The bluetooth page: the radio, the devices already paired, and whatever
// else is in the air.
//
// DISCOVERY LIVES HERE AND NOWHERE ELSE IN THE SHELL, which is a rule rather
// than an accident. It has a different rhythm from reconnecting to something
// already known: it needs the adapter scanning, it fills the list with
// strangers' headphones, and pairing asks questions. A panel hanging off the
// bar answers "reconnect my headset" and stops there -- the island carried
// exactly such a card once, listing paired devices only -- and this window is
// where everything past that was sent. It is the same split NetworkPage makes
// over the password field, for the same reason.
//
// EXCEPT THAT ONE THIRD OF IT CANNOT BE DELIVERED, and the page says so
// instead of pretending. Read out of the module's own type registration
// (/usr/lib/qt6/qml/Quickshell/Bluetooth/quickshell-bluetooth.qmltypes),
// BluetoothDevice exports exactly five methods -- connect, disconnect, pair,
// cancelPair, forget -- plus a read-only `pairing` flag. There is no agent
// type in the module and no signal carrying a pairing request. So a device
// that answers pair() with "type the PIN" or "do these numbers match?" has
// nowhere on this page to be answered, and the attempt just sits there until
// BlueZ gives up. Only "just works" pairing can complete here. The note in the
// last section says that out loud rather than leaving it to be discovered as a
// failure.
//
// Everything else comes off Quickshell's BlueZ backend: nothing is polled and
// no bluetoothctl is spawned to read state. `bluetoothctl show` was used to
// check what this adapter actually reports -- including the 60-second
// DiscoverableTimeout the visibility row explains -- but the only bluetoothctl
// that runs from this file is the one the user asks for by name.

pragma ComponentBehavior: Bound

import Quickshell.Bluetooth
import QtQuick
import qs
import qs.modules.settings.model

Page {
    id: root

    title: "Bluetooth"
    glyph: Icons.bluetooth
    // The words someone would type and expect to land here, including the ones
    // that appear nowhere on the page. "airpods" is in because it is what the
    // one paired device on this machine is called, and nobody searching for it
    // will type "audio sink"; "gamepad" and "mouse" because the thing you go
    // looking for is the object on the desk, not the word "device".
    keywords: ["bluetooth", "bt", "pair", "pairing", "headphones", "headset", "airpods", "controller", "gamepad", "mouse", "keyboard", "speaker", "device"]

    // ---------------- The adapter ----------------
    //
    // May be null, and not only on a machine with no bluetooth: BlueZ arrives
    // over D-Bus, so at the moment this page is built there is often no adapter
    // yet. Every read below tolerates that rather than guarding it once.
    readonly property var adapter: Bluetooth.defaultAdapter

    readonly property int adapterState: root.adapter?.state ?? BluetoothAdapterState.Disabled
    readonly property bool radioOn: root.adapter?.enabled ?? false

    // Paired first by connection, then by name: the row worth clicking is at
    // the top whether you came to connect or to disconnect. `bonded` is
    // accepted alongside `paired` because they are not the same bit in BlueZ --
    // a device can be paired without the keys having been stored -- and a
    // device in either state is one this machine already knows.
    readonly property var pairedDevices: {
        const all = Bluetooth.devices?.values ?? [];
        return all.filter(d => d.paired || d.bonded).sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            return root.displayName(a).localeCompare(root.displayName(b));
        });
    }

    // Everything else the scan turned up. NAMED ONES FIRST, and the unnamed
    // ones are kept rather than filtered out: most of them are LE beacons
    // nobody came here to pair, but a device that has not answered the name
    // request yet is indistinguishable from one, and hiding the headset you are
    // holding because it was half a second slow is the worse failure. Sorting
    // them to the bottom costs nothing and does the same job.
    readonly property var availableDevices: {
        const all = Bluetooth.devices?.values ?? [];
        return all.filter(d => !d.paired && !d.bonded).sort((a, b) => {
            const an = a.name || a.deviceName || "";
            const bn = b.name || b.deviceName || "";
            if ((an !== "") !== (bn !== ""))
                return an !== "" ? -1 : 1;
            return an.localeCompare(bn) || (a.address ?? "").localeCompare(b.address ?? "");
        });
    }

    // ---------------- Discovery lifetime ----------------
    //
    // ONLY WHILE THE PAGE IS ON SCREEN. The page exists, with its bindings live,
    // from the first time the settings are opened until the shell ends, so tied
    // to anything else this would leave the adapter scanning for ever.
    //
    // That is not a tidiness argument. A discovering adapter keeps the radio
    // transmitting inquiry scans, which costs power on both ends -- a connected
    // headset's battery included -- and it keeps appending every LE beacon in
    // range to Bluetooth.devices, so the list the user comes back to is longer
    // and worse every minute it was left running.
    //
    // A Binding and not an onOnScreenChanged handler, for the reason NetworkPage
    // gives about its scanner: the adapter arrives over D-Bus and can appear
    // AFTER the page is built, and a handler that already fired would never
    // notice. A binding re-evaluates when `adapter` stops being null -- and
    // also when the radio is switched off, which is the other way this would
    // otherwise be left writing to a dead adapter.
    Binding {
        target: root.adapter
        property: "discovering"
        value: root.onScreen && root.radioOn && root.scanning
    }

    // The scan switch in the last section writes this, not `discovering`
    // directly: the binding above owns that property, and a second writer to it
    // would be overwritten on the next re-evaluation. Starts true so opening
    // the page starts looking -- which is the only reason anyone opens it --
    // and the switch is there to stop it without leaving.
    property bool scanning: true

    // ---------------- Names ----------------
    //
    // `||` AND NOT `??`, which is the trap in this particular API. Both `name`
    // and `deviceName` are QString in the type registration, so a device that
    // has not reported a name arrives as an EMPTY STRING, not as null or
    // undefined -- and `??` only falls through on those two. Written with `??`
    // this returns "" and the row is blank where the device should
    // be. It is a fact about the TYPES and not about this page: anywhere that
    // falls back through a QString coming out of a Quickshell backend wants
    // `||`, and `??` there is a bug that only shows itself on a device that
    // never reported a name.
    function displayName(device: var): string {
        if (!device)
            return "";
        return device.name || device.deviceName || device.address || "Unknown device";
    }

    // BlueZ derives `icon` from the device's class-of-device field, so the
    // strings are its own small fixed vocabulary rather than anything this
    // shell chose. Only the ones worth telling apart at a glance are listed:
    // everything unrecognised falls back to the bluetooth mark, so a value not
    // handled here costs a generic glyph and nothing else -- which is why this
    // is a short list and not an attempt at the whole table.
    function deviceGlyph(icon: string): string {
        switch (icon) {
        case "audio-headset":
            return Icons.headset;
        case "audio-headphones":
            return Icons.headphones;
        case "audio-card":
        case "multimedia-player":
            return Icons.speaker;
        case "input-gaming":
            return Icons.gamepad;
        case "input-keyboard":
            return Icons.keyboard;
        case "input-mouse":
        case "input-tablet":
            return Icons.mouse;
        case "phone":
            return Icons.cellphone;
        case "computer":
            return Icons.laptop;
        default:
            return Icons.bluetooth;
        }
    }

    // ---------------- Radio ----------------
    Section {
        title: "Adapter"

        ToggleRow {
            glyph: Icons.bluetooth
            label: "Bluetooth"
            checked: root.radioOn

            // Disabled for the two states that PERSIST and cannot be clicked out
            // of, and deliberately not for Enabling/Disabling. Powering a
            // controller up takes about a second, and disabling the row for that
            // second reads as a glitch rather than as information; the line
            // below says what is happening instead. Blocked, by contrast, lasts
            // until something outside this window is touched.
            enabled: root.adapter !== null && root.adapterState !== BluetoothAdapterState.Blocked

            onToggled: value => {
                if (root.adapter)
                    root.adapter.enabled = value;
            }
        }

        Note {
            id: adapterNote

            visible: adapterNote.text !== ""
            tone: !root.adapter || root.adapterState === BluetoothAdapterState.Blocked
                ? "warning" : "muted"

            text: {
                if (!root.adapter)
                    return "No Bluetooth adapter found.";

                switch (root.adapterState) {
                case BluetoothAdapterState.Blocked:
                    // Two different blocks with the same name in BlueZ, and
                    // only one of them has a fix that can be typed, so both are
                    // named: telling someone to run rfkill when the switch on
                    // the side of the machine is off wastes the one instruction
                    // they were given.
                    return "The adapter is blocked. `rfkill unblock bluetooth` clears a soft block; "
                        + "a hardware switch or key has to clear a hard one.";
                case BluetoothAdapterState.Enabling:
                    return "Turning on…";
                case BluetoothAdapterState.Disabling:
                    return "Turning off…";
                default:
                    return "";
                }
            }
        }

        // Only when the radio is on, because it is the radio's own setting:
        // shown while the adapter is off it would be a switch that silently
        // does nothing, and BlueZ resets discoverable on power-up anyway.
        ToggleRow {
            visible: root.radioOn

            glyph: Icons.eye
            label: "Visible to other devices"
            checked: root.adapter?.discoverable ?? false

            onToggled: value => {
                if (root.adapter)
                    root.adapter.discoverable = value;
            }
        }

        // THIS SWITCH TURNS ITSELF BACK OFF, and without this line that looks
        // like a bug in the window. BlueZ expires discoverability on its own
        // timer -- `bluetoothctl show` on this adapter reports
        // DiscoverableTimeout 0x3c, sixty seconds -- and when it does, the
        // property changes underneath and the switch visibly flips back.
        //
        // The number is read from the adapter rather than written here: it is
        // BlueZ's setting, changeable with `bluetoothctl discoverable-timeout`,
        // and a hardcoded "60" would be a sentence in a settings window that
        // quietly stops being true. Zero means it never expires, which is a
        // different sentence rather than "0 seconds".
        //
        // Setting discoverableTimeout to 0 from here was the other option and
        // is not taken: leaving a machine permanently announcing itself is a
        // decision for the person who owns it, not a side effect of flipping a
        // switch labelled "visible".
        Note {
            visible: root.radioOn && (root.adapter?.discoverable ?? false)

            text: {
                const timeout = root.adapter?.discoverableTimeout ?? 0;
                if (timeout === 0)
                    return "Visible until this is switched off again.";
                return `Visible for ${timeout} seconds — BlueZ's own timeout, not this window's. `
                    + "The switch will go back off by itself.";
            }
        }
    }

    // ---------------- Paired ----------------
    Section {
        title: "My devices"

        // Each case is a different thing to do about it, which is why this is
        // not one "nothing here": the radio being off is fixed by the switch
        // above, and an empty list is fixed in the section below.
        Note {
            id: pairedNote

            visible: pairedNote.text !== ""
            text: {
                if (!root.adapter)
                    return "No adapter, so nothing can be paired.";
                if (!root.radioOn)
                    return "Bluetooth is off. Turn it on above to reach paired devices.";
                if (root.pairedDevices.length === 0)
                    return "Nothing paired yet. Devices you pair below appear here.";
                return "";
            }
        }

        Group {
            long: true

            Repeat {
                model: root.radioOn ? root.pairedDevices : []

                ListRow {
                    id: paired

                    required property var modelData

                    readonly property var deviceState: paired.modelData?.state
                    readonly property real level: paired.modelData?.battery ?? 1

                    glyph: root.deviceGlyph(paired.modelData?.icon ?? "")
                    label: root.displayName(paired.modelData)
                    selected: paired.modelData?.connected ?? false
                    busy: paired.deviceState === BluetoothDeviceState.Connecting
                        || paired.deviceState === BluetoothDeviceState.Disconnecting

                    // Toned only once it is worth acting on. A percentage that is
                    // amber at 90% is one nobody reads by the second week.
                    reading: paired.modelData?.batteryAvailable
                        ? `${Math.round(paired.level * 100)}%` : ""
                    readingTone: paired.level <= 0.15 ? "critical"
                        : paired.level <= 0.3 ? "warning" : "normal"

                    // Says what a click will do, or what is already happening.
                    mark: {
                        switch (paired.deviceState) {
                        case BluetoothDeviceState.Connecting:
                            return "connecting…";
                        case BluetoothDeviceState.Disconnecting:
                            return "disconnecting…";
                        case BluetoothDeviceState.Connected:
                            return "connected";
                        default:
                            return "connect";
                        }
                    }

                    // Spelled out rather than given a glyph, as on the network
                    // page: it throws away the pairing keys.
                    buttons: [{ id: "forget", text: "Forget", danger: true }]
                    onPressed: paired.modelData?.forget()

                    onChosen: {
                        const device = paired.modelData;
                        if (!device)
                            return;

                        if (device.connected) {
                            device.disconnect();
                            return;
                        }

                        // TRUSTED ON THE WAY IN, and this is the fix for a real
                        // failure rather than a nicety. An untrusted device
                        // connects, and then BlueZ does not bring its audio
                        // profiles up on its own: the AirPods here appeared in
                        // `bluetoothctl` as connected while PipeWire had no sink
                        // for them at all, and they only became an output after a
                        // second, manual "connect the audio" from a tray menu.
                        //
                        // Deliberately connecting a device from this window IS
                        // the statement that it is trusted; Forget clears it with
                        // everything else.
                        device.trusted = true;
                        device.connect();
                    }
                }
            }
        }
    }

    // ---------------- Unpaired ----------------
    Section {
        title: "Available devices"

        // A PLAIN LINE AND NOT A HINT: it has to be read BEFORE the first click,
        // because the failure it describes is a pairing attempt that never
        // finishes and never says why.
        //
        // Kept to what someone can act on. The reason there is no agent is in
        // this file's header, where it belongs; here it only has to say what
        // will not work and where the job lives instead.
        Note {
            text: "Pairing from this window only works for devices that pair without asking a question. "
                + "There is no way to answer a PIN or a \"do these numbers match?\" confirmation here, "
                + "so those attempts stall silently — pair them with bluetoothctl instead."
        }

        // The escape hatch, and it OPENS rather than just being named: a limit
        // is only honest if the way round it is one click away. NetworkPage
        // does the same with nm-connection-editor, for the enterprise and
        // hidden rows it cannot build a profile for -- see its header.
        ButtonsRow {
            buttons: [{ id: "bluetoothctl", text: "Open bluetoothctl", glyph: Icons.terminal }]
            onPressed: Terminal.run(["bluetoothctl"])
        }

        // The scan switch. It writes root.scanning and never `discovering`
        // itself -- see the Binding at the top of this file, which owns that
        // property -- but it READS the adapter, so what it shows is what BlueZ
        // is actually doing rather than what was asked for.
        ToggleRow {
            glyph: Icons.refresh
            label: "Scan for nearby devices"
            checked: root.adapter?.discovering ?? false
            enabled: root.radioOn
            onToggled: value => root.scanning = value
        }

        Note {
            id: scanNote

            visible: scanNote.text !== ""
            text: {
                if (!root.radioOn)
                    return "";
                if (!root.scanning)
                    return "Scanning is off. Nothing new will appear until it is on.";
                if (root.availableDevices.length === 0)
                    return "Looking…";
                return "";
            }
        }

        Group {
            long: true

            Repeat {
                model: root.radioOn ? root.availableDevices : []

                ListRow {
                    id: available

                    required property var modelData

                    readonly property bool isPairing: available.modelData?.pairing ?? false

                    // No address beside the name: displayName already falls back
                    // to it for a device that has not reported one.
                    glyph: root.deviceGlyph(available.modelData?.icon ?? "")
                    label: root.displayName(available.modelData)
                    busy: available.isPairing
                    mark: available.isPairing ? "pairing…" : "pair"

                    // Cancel is the ONLY way out of a stalled attempt. A pairing
                    // that is waiting for a PIN this window cannot show will
                    // otherwise sit there until BlueZ times it out, and until it
                    // does, the device refuses every other attempt -- including
                    // bluetoothctl's.
                    buttons: available.isPairing ? [{ id: "cancel", text: "Cancel" }] : []
                    onPressed: available.modelData?.cancelPair()

                    onChosen: {
                        const device = available.modelData;

                        // A second click on a row that is already pairing does NOT
                        // cancel. That is Cancel's job, and calling pair() again
                        // mid-attempt is how you end up with two outstanding
                        // requests to a device that could not answer the first.
                        if (!device || device.pairing)
                            return;

                        // Trusted before pairing, for the reason written at the
                        // connect handler above: a freshly paired headset would
                        // connect with no audio, and a controller with no input.
                        device.trusted = true;
                        device.pair();
                    }
                }
            }
        }
    }
}
