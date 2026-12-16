// The network page: the radio switch, and everything in range.
//
// THIS IS THE ONE PLACE IN THE SHELL THAT TAKES A PASSWORD, and the rule
// behind that is that a form does not belong in a panel hanging off the bar.
// The island carried a Wi-Fi card once and it refused the job on exactly those
// grounds: it showed what was in range and handed anything it did not already
// know to nm-connection-editor rather than grow a field. This page is where
// that refusal sent the work, so the inline field below is the payoff for it
// rather than a contradiction of it. The card itself is gone -- this page had
// replaced it -- and the rule stands here on its own.
//
// Everything comes off Quickshell's NetworkManager backend: no nmcli is
// spawned, nothing is polled, and the list moves on NetworkManager's own
// signals. `nmcli device wifi list` was used to check what the surrounding
// air actually looks like -- WPA1/WPA2 mixes, a 2.4 and a 5 GHz side of the
// same router, one distant network at 19% -- but no nmcli runs from here.
//
// WHAT IT STILL WILL NOT DO: enterprise (EAP) and hidden networks. Both need
// a full connection profile, and NMSettings is not creatable from QML, so
// there is no honest way to build one here. Those rows say what they are and
// OPEN nm-connection-editor rather than merely naming it: a limit is only
// honest if the way round it is one click away. BluetoothPage answers its own
// missing third the same way, with bluetoothctl.

pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Networking
import QtQuick
import qs
import qs.modules.settings.model

Page {
    id: root

    title: "Network"
    glyph: Icons.wifi
    // The words someone would type into the search box and expect to land
    // here, including the ones that appear nowhere on the page: "hotspot" and
    // "ssid" are what a router's label calls these things, "password" is what
    // the field below is for even though the row calls it nothing.
    keywords: ["wifi", "wi-fi", "wireless", "internet", "connection", "network", "ssid", "password", "hotspot", "ethernet"]

    // ---------------- The adapter ----------------
    readonly property var wifiDevice: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null

    // Connected first, then the ones already saved, then alphabetically. The
    // two rows worth clicking are at the top, and past that a stable order
    // matters more than a clever one: a list sorted by signal strength
    // reshuffles itself under the pointer every few seconds, which is how you
    // click the wrong network.
    //
    // Note what this binding does NOT read: signalStrength. It changes
    // constantly, and reading it here would rebuild the whole list -- and
    // every delegate in it -- on every sample.
    readonly property var networks: {
        const all = root.wifiDevice?.networks?.values ?? [];
        return all.slice().sort((a, b) => {
            if (a.connected !== b.connected)
                return a.connected ? -1 : 1;
            if (a.known !== b.known)
                return a.known ? -1 : 1;
            return (a.name ?? "").localeCompare(b.name ?? "");
        });
    }

    // ---------------- The scanner ----------------
    //
    // ONLY WHILE THE PAGE IS ON SCREEN. The page exists, with its bindings live,
    // from the first time the settings are opened until the shell ends, so tied
    // to anything else this would leave the radio scanning for ever.
    //
    // A Binding and not an onOnScreenChanged handler: the adapter can appear
    // AFTER the page is built -- a USB dongle, or NetworkManager still coming
    // up at login -- and a handler that already fired would never notice.
    // A binding re-evaluates when wifiDevice stops being null.
    Binding {
        target: root.wifiDevice
        property: "scannerEnabled"
        value: root.onScreen && Networking.wifiEnabled
    }

    // ---------------- Password state, held HERE and not in the row ----------------
    //
    // BY NETWORK NAME, AT PAGE LEVEL. A row only lives as long as its network is
    // in the scan, and a distant one drops out of a sample and comes back in the
    // next: a half-typed password held in the row would go with it.
    //
    // The key is only as unique as the SSID -- if the backend ever hands back two
    // entries with the same name, both rows would open at once. Not seen here, and
    // not worth a synthetic id until it is.
    //
    // THE DRAFT IS DROPPED THE MOMENT IT IS NOT BEING TYPED: on joining, on
    // Escape, and on leaving the page. It is never written anywhere.
    property string pskFor: ""
    property string pskDraft: ""

    // The failure line, same reasoning: connectionFailed arrives on the
    // network object some seconds after the click.
    property string failedFor: ""
    property string failedText: ""

    function openPsk(name: string): void {
        root.pskFor = name;
        root.pskDraft = "";
        root.failedFor = "";
        root.failedText = "";
    }

    function closePsk(): void {
        root.pskFor = "";
        root.pskDraft = "";
    }

    onOnScreenChanged: {
        if (!root.onScreen)
            root.closePsk();
    }

    // What choosing a row does, which depends on what the network is.
    function choose(network: var, asking: bool): void {
        if (!network)
            return;

        if (network.connected) {
            network.disconnect();
            return;
        }

        const security = network.security ?? WifiSecurityType.Unknown;

        // Already saved: NetworkManager has the secret, so this never needs to
        // ask for it -- including for enterprise ones, which is why this test
        // comes before the EAP one.
        if (network.known) {
            network.connect();
            return;
        }

        // A profile, not a password. See the header: NMSettings cannot be built
        // from QML, so this is handed to the tool that can.
        if (root.isEnterprise(security)) {
            Quickshell.execDetached(["nm-connection-editor"]);
            return;
        }

        if (!root.needsPassword(security)) {
            network.connect();
            return;
        }

        // A second click on an open field closes it, so the row is its own way
        // out of the state it just entered.
        if (asking)
            root.closePsk();
        else
            root.openPsk(network.name);
    }

    // ---------------- What a security type means for us ----------------
    //
    // Split by what the UI has to DO about it, not by protocol family, which
    // is why WEP sits next to WPA3-SAE here: both are "one secret, we can ask
    // for it".
    //
    // Owe is counted as open on purpose -- Opportunistic Wireless Encryption
    // encrypts the link with no shared secret at all, so asking for a password
    // would be asking for something that does not exist. Unknown falls to the
    // password side: a network whose security we cannot read is far more
    // likely to want one than not, and offering a field that turns out to be
    // unnecessary is a smaller failure than a click that silently does nothing.
    function needsPassword(security: int): bool {
        switch (security) {
        case WifiSecurityType.Open:
        case WifiSecurityType.Owe:
            return false;
        default:
            return true;
        }
    }

    // The ones that need a certificate, an identity, or a RADIUS server --
    // in other words a whole connection profile, which is what NMSettings
    // would build and NMSettings cannot be created from QML. Wpa3SuiteB192 is
    // in here rather than with the WPA3 personal case above: the 192-bit
    // suite-B mode is enterprise, whatever its name suggests.
    function isEnterprise(security: int): bool {
        switch (security) {
        case WifiSecurityType.Wpa3SuiteB192:
        case WifiSecurityType.Wpa2Eap:
        case WifiSecurityType.WpaEap:
        case WifiSecurityType.DynamicWep:
        case WifiSecurityType.Leap:
            return true;
        default:
            return false;
        }
    }

    // Four buckets over a 0..1 double. Quarters, because that is what the
    // glyphs draw -- the font has exactly four arc counts plus an empty one,
    // so any finer mapping would be arithmetic that never reaches the screen.
    function strengthGlyph(strength: real): string {
        if (strength >= 0.75)
            return Icons.wifi;
        if (strength >= 0.5)
            return Icons.wifi3;
        if (strength >= 0.25)
            return Icons.wifi2;
        if (strength > 0)
            return Icons.wifi1;
        return Icons.wifiFaint;
    }

    // Plain words, not ConnectionFailReason.toString(). That returns the
    // enumerator's own name -- "NoSecrets" -- which is a sentence about
    // NetworkManager's internals, and the person reading it typed a password
    // wrong. Only the one case anybody can act on gets its own wording; the
    // rest are genuinely indistinguishable from where the user is sitting.
    function failureText(reason: int): string {
        if (reason === ConnectionFailReason.NoSecrets)
            return "Wrong password";
        return "Could not connect";
    }

    // ---------------- Radio ----------------
    Section {
        title: "Wi-Fi"

        ToggleRow {
            glyph: Networking.wifiEnabled ? Icons.wifi : Icons.wifiOff
            label: "Wi-Fi"
            checked: Networking.wifiEnabled
            // wifiHardwareEnabled is the physical kill switch. With it off the
            // soft switch cannot be turned on at all, so the row is disabled
            // rather than taking a click that would do nothing -- and the line
            // below says why.
            enabled: Networking.wifiHardwareEnabled
            onToggled: value => Networking.wifiEnabled = value
        }

        // Only there when it is true, which is almost never. A permanent
        // caption explaining a condition that does not apply is noise the eye
        // learns to skip, and then misses on the day it matters.
        Note {
            visible: !Networking.wifiHardwareEnabled
            tone: "warning"
            text: "The wireless adapter is switched off in hardware. "
                + "A key on the keyboard or a switch on the machine has to turn it back on."
        }
    }

    // ---------------- Networks ----------------
    Section {
        title: "Networks"

        // The one line there is when there are no rows. Each case
        // is a different thing to do about it, which is why it is not a single
        // "nothing here": the radio being off is fixed by the switch above,
        // a missing adapter is not fixable from this window at all, and an
        // empty list with the scanner running just means waiting a second.
        Note {
            id: state

            visible: state.text !== ""
            text: {
                if (!root.wifiDevice)
                    return "No wireless adapter found.";
                if (!Networking.wifiEnabled)
                    return "Wi-Fi is off. Turn it on above to see what is in range.";
                if (root.networks.length === 0)
                    return "Scanning…";
                return "";
            }
        }

        // Capped: how many rows there are is decided by the neighbours.
        Group {
            long: true

            // The networks are live objects, so no key: the same one keeps its
            // rows through a re-sort, and with them the field being typed in.
            Repeat {
                model: Networking.wifiEnabled ? root.networks : []

                Group {
                    id: entry

                    required property var modelData

                    readonly property string name: entry.modelData?.name ?? ""
                    readonly property int security: entry.modelData?.security ?? WifiSecurityType.Unknown
                    readonly property bool known: entry.modelData?.known ?? false
                    readonly property bool connected: entry.modelData?.connected ?? false
                    readonly property bool enterprise: root.isEnterprise(entry.security)
                    readonly property bool asking: root.pskFor !== "" && root.pskFor === entry.name
                    readonly property bool failed: root.failedFor !== "" && root.failedFor === entry.name

                    // The failure arrives on the network object, not from the
                    // call that started it: connect() and connectWithPsk()
                    // return immediately and the verdict comes back seconds
                    // later over D-Bus.
                    readonly property Connections verdict: Connections {
                        target: entry.modelData

                        // A wrong password leaves the field open with what was
                        // typed still in it: the correction is usually one
                        // character.
                        function onConnectionFailed(reason): void {
                            root.failedFor = entry.name;
                            root.failedText = root.failureText(reason);
                        }

                        function onConnectedChanged(): void {
                            if (entry.connected && entry.asking)
                                root.closePsk();
                        }
                    }

                    ListRow {
                        glyph: root.strengthGlyph(entry.modelData?.signalStrength ?? 0)
                        label: entry.name
                        labelGlyph: root.needsPassword(entry.security) ? Icons.lock : ""

                        selected: entry.connected
                        busy: entry.modelData?.stateChanging ?? false

                        // NetworkManager's own name for the security type and
                        // not a word chosen here: "WPA2 Enterprise" is what the
                        // person who set the network up will recognise.
                        detail: entry.enterprise && !entry.known
                            ? WifiSecurityType.toString(entry.security)
                                + " · needs a certificate. Opens the network editor."
                            : ""

                        // Says what a click will do rather than repeating what
                        // the row already shows.
                        mark: {
                            if (entry.connected)
                                return "connected";
                            if (entry.modelData?.stateChanging)
                                return "connecting…";
                            if (entry.known)
                                return "connect";
                            if (entry.enterprise)
                                return "set up";
                            return entry.asking ? "" : "join";
                        }

                        // Spelled out rather than given a glyph: it throws away a
                        // stored password, and every icon that could stand for
                        // that is also the icon for "close this".
                        buttons: entry.known
                            ? [{ id: "forget", text: "Forget", danger: true }] : []

                        onChosen: root.choose(entry.modelData, entry.asking)
                        onPressed: {
                            if (entry.asking)
                                root.closePsk();
                            entry.modelData?.forget();
                        }
                    }

                    // UNDER ITS NETWORK AND NOT IN A DIALOG. Which network is
                    // being joined is the one thing that must not be in doubt
                    // while typing a secret.
                    FieldRow {
                        visible: entry.asking
                        secret: true
                        grabs: true
                        placeholder: "Password"
                        hint: "Enter to join · Esc to cancel"

                        stored: entry.asking ? root.pskDraft : ""
                        error: entry.failed ? root.failedText : ""
                        retryable: true

                        onEdited: text => {
                            root.pskDraft = text;
                            // Typing is the answer to "wrong password", so the
                            // complaint goes away as soon as it is acted on.
                            root.failedFor = "";
                        }

                        // An empty field is a stray Enter, not a request:
                        // connectWithPsk("") would fail with NoSecrets and be
                        // reported back as a wrong password.
                        onCommitted: text => {
                            if (text !== "")
                                entry.modelData?.connectWithPsk(text);
                        }

                        onCancelled: root.closePsk()
                    }

                    // The same failure for a network with no field open, such as
                    // a saved one.
                    Note {
                        visible: entry.failed && !entry.asking
                        tone: "critical"
                        text: root.failedText
                    }
                }
            }
        }
    }
}
