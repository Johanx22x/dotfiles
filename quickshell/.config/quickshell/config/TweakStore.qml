// What the compositor is told -- gaps, border, rounding, pointer, cursor,
// keyboard, push-to-talk: ~/.local/state/desktop-tweaks, written by the
// `desktop-tweak` script. Read through Config.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs

Singleton {
    id: root

    // ---------------- What the compositor is told ----------------
    //
    // NOT Theme CONSTANTS, and this is the clearest case on the page for why
    // some appearance settings cannot be: none of these is drawn by the
    // shell. The compositor puts the border, the gaps and the rounded corners
    // on every window on the machine, including all the ones this shell knows
    // nothing about, and it owns the pointer and the mouse. The shell only
    // reads them so the settings window has something to show.
    //
    // ONE FILE AND ONE SCRIPT FOR ALL OF THEM, AND FOR EVERY COMPOSITOR. That
    // is two changes from how the border alone used to work. It had its own
    // state file, its own script and its own reader function in hyprland.lua --
    // three new pieces for every value, and the moment gaps, rounding,
    // sensitivity and the cursor followed, that was thirty. And a second
    // compositor would have doubled whatever was left. `desktop-tweak` owns the
    // lot: one tab-separated file here, and one generated override file per
    // flavor (tweaks.lua for Hyprland, tweaks.kdl for niri) written from it.
    //
    // WHICH IS WHY NOTHING IN THIS SECTION BRANCHES ON THE COMPOSITOR. The
    // values mean the same thing on both -- the script is where the spelling
    // differs -- and the page that shows them asks `Compositor.can("inputConfig")`
    // rather than which one is running.
    //
    // Parsed rather than aliased, because the file is a small table and QML
    // has no reader for one. The defaults repeated below are the script's own
    // -- the two have to agree, and the script is the copy that gets to
    // refuse a value.
    property var tweaks: ({})

    readonly property int gapsIn: root.tweakInt("gaps-in", 5)
    readonly property int gapsOut: root.tweakInt("gaps-out", 20)
    readonly property int rounding: root.tweakInt("rounding", 10)
    readonly property int borderSize: root.tweakInt("border", 2)
    // In HUNDREDTHS of Hyprland's -1.0..1.0, the same units the script keeps
    // them in: bash has no floating point, and a settings window that had to
    // agree with it about rounding would be one more place to disagree.
    readonly property int sensitivity: root.tweakInt("sensitivity", 0)
    readonly property string accel: root.tweaks["accel"] ?? "adaptive"
    readonly property bool naturalScroll: (root.tweaks["natural-scroll"] ?? "0") === "1"
    readonly property int repeatRate: root.tweakInt("repeat-rate", 25)
    readonly property int repeatDelay: root.tweakInt("repeat-delay", 600)
    // Empty means "whatever the system already has". There is no sensible
    // default to invent: the theme in use came from the distribution.
    readonly property string cursorTheme: root.tweaks["cursor-theme"] ?? ""
    readonly property int cursorSize: root.tweakInt("cursor-size", 24)
    // ON when nothing says otherwise, which is the opposite default to
    // naturalScroll above and deliberate: the machine this repository
    // describes installs a pack of themes built from the same Material 3
    // roles the shell paints with, and leaving them unused until somebody
    // finds the switch is a worse first impression than the pointer simply
    // matching. The fallback has to agree with desktop-tweak's own default
    // for the key, or the switch shows one thing and the script does another.
    readonly property bool cursorAuto: (root.tweaks["cursor-auto"] ?? "1") === "1"

    // ---------------- Push to talk ----------------
    //
    // IN THE TWEAK STORE AND NOT IN config.json, although the switch that
    // flips it is a settings row like any other. The value is not the shell's
    // to keep: what it means is a pair of KEYBINDS in the compositor, written
    // by desktop-tweak into the generated override file, and the shell is only
    // the thing those binds call. A copy here would be a second answer to
    // "is push-to-talk on" that nothing keeps in step with the binds.
    //
    // OFF unless the store says otherwise, and the fallback has to agree with
    // desktop-tweak's own default for the key -- see cursorAuto above for why
    // that agreement is load-bearing. Off is also the only safe default: on
    // means the microphone is closed, and a machine that came up muted without
    // anyone asking is a machine whose microphone looks broken.
    readonly property bool pushToTalk: (root.tweaks["ptt"] ?? "0") === "1"

    // The keysym the binds are written on: "backslash", "F13", or "code:NN"
    // for a key xkb has no name for. Shown verbatim in the settings window
    // rather than prettied up, because it is literally what goes into the
    // bind -- a row that said "\" while the file said something else would be
    // the harder of the two to debug.
    readonly property string pushToTalkKey: root.tweaks["ptt-key"] ?? "backslash"

    // ---------------- Keyboard layouts ----------------
    //
    // THE LIST IS THE STATE AND THE FIRST ENTRY IS THE ACTIVE LAYOUT. There is
    // no index kept here: on Hyprland switching rotates the cycle, so
    // "us,latam" becomes "latam,us" and back. The argument for that shape is in
    // desktop-tweak's header -- the short version is that Hyprland's own
    // active-layout index is session-only and is reset by anything that
    // re-applies the input block, including changing the mouse speed on the
    // same settings page. On niri the compositor keeps the index and the list
    // stays put, which is what keyboardLayoutIndex below is about.
    //
    // Either way this is the whole truth about WHICH LAYOUTS EXIST, and both
    // the bar's indicator and the settings page read it from here.
    readonly property var keyboardLayouts: (root.tweaks["layouts"] ?? "us")
        .split(",").map(code => code.trim()).filter(code => code !== "")

    // WHICH OF THEM IS ACTIVE, and the answer comes from two different places
    // because the two compositors keep it in two different ones.
    //
    // Hyprland's own index is session-only and is thrown away by anything that
    // re-applies the input block -- including changing the mouse speed on the
    // same settings page -- so nothing outside the compositor can trust it. The
    // list is rotated instead and the FIRST entry is the active one, which is
    // the whole argument in desktop-tweak's header.
    //
    // niri publishes the index and keeps it: `niri msg -j keyboard-layouts`
    // answers with the names and which one is current, and the shell watches
    // that live. So there the list stays in the order it was written and the
    // index says where in it we are -- no rotation, and the pill cannot drift
    // from what the keyboard is doing because it is reading the keyboard.
    readonly property int keyboardLayoutIndex: {
        if (!Compositor.can("keyboardLayout"))
            return 0;
        const i = Compositor.keyboardLayouts.currentIndex ?? 0;
        // Guarded: the compositor's list and this one come from different
        // places and a config edit can leave them disagreeing for an instant.
        return i < root.keyboardLayouts.length ? i : 0;
    }

    readonly property string keyboardLayout:
        root.keyboardLayouts[root.keyboardLayoutIndex] ?? "us"

    // Four, and it is xkb's limit rather than a choice: a keymap has four
    // groups and a fifth layout is parsed, accepted and then never reached.
    // The script refuses it; this is the copy the settings window uses to stop
    // offering what would be refused.
    readonly property int keyboardLayoutMax: 4

    // Change WHICH layouts exist, keeping the order given -- the first one
    // becomes the active one. Debounced through setTweak like every other
    // value on that page.
    function setKeyboardLayouts(codes: var): void {
        root.setTweak("layouts", codes.join(","));
    }

    // Change which of them is active, and step the cycle. Both go through the
    // script rather than rotating the array here, and that is deliberate:
    // SUPER + K runs the same command, and one implementation of "rotate" is
    // what keeps the keybind and the window from disagreeing about the order.
    // The new value comes back through the file watcher below.
    function useKeyboardLayout(code: string): void {
        Quickshell.execDetached(["desktop-tweak", "layout", code]);
    }

    // STEPPING IT GOES TO WHOEVER OWNS THE ANSWER. Where the compositor keeps a
    // readable index, ask the compositor to move it -- rotating the stored list
    // there would fight the index and the two would disagree. Where it does
    // not, the script rotates the list, which is the only place the answer can
    // live. SUPER + K runs the same code path either way, so the keybind and
    // the settings window cannot drift apart.
    function cycleKeyboardLayout(): void {
        if (Compositor.can("keyboardLayout"))
            Compositor.switchKeyboardLayout();
        else
            Quickshell.execDetached(["desktop-tweak", "layout", "next"]);
    }

    // ---------------- What the layout codes mean ----------------
    //
    // `latam` is what the compositor takes and "Spanish (Latin American)" is
    // what a person is looking for, so the settings list needs both. Ninety-
    // nine of them, read out of xkb's own rules file by the script.
    //
    // LOADED ON DEMAND AND ONCE. Nothing at startup needs it -- the bar shows
    // the code -- so the process runs the first time something asks: opening
    // the Input page, or hovering the pill for its tooltip. Both call
    // ensureLayoutNames(); whichever gets there first pays for it.
    property var layoutNames: ({})

    function ensureLayoutNames(): void {
        if (!layoutNamesProcess.running && Object.keys(root.layoutNames).length === 0)
            layoutNamesProcess.running = true;
    }

    // The English name for a code, or the code itself. Falling back to the
    // code is not a placeholder: before the table has loaded, and on a system
    // whose rules file is missing, the code is a true answer and "Unknown" is
    // not.
    function layoutName(code: string): string {
        return root.layoutNames[code] ?? code;
    }

    Process {
        id: layoutNamesProcess

        command: ["desktop-tweak", "layouts"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = ({});

                for (const line of (text || "").split("\n")) {
                    const at = line.indexOf("\t");
                    if (at < 0)
                        continue;
                    parsed[line.slice(0, at)] = line.slice(at + 1).trim();
                }

                root.layoutNames = parsed;
            }
        }
    }

    function tweakInt(key: string, fallback: int): int {
        const parsed = parseInt(root.tweaks[key]);
        return isNaN(parsed) ? fallback : parsed;
    }

    // The map moves at once and the script is called when the value settles,
    // for the reason setOpacity gives: a stepper repeats sixteen times a
    // second while held, and each one would otherwise be a process and a
    // round trip to the compositor.
    //
    // KEYED, so two different rows changed inside the same 150ms each get
    // their own call rather than one of them being lost.
    property var pendingTweaks: ({})

    function setTweak(key: string, value: var): void {
        const next = Object.assign({}, root.tweaks);
        next[key] = String(value);
        root.tweaks = next;

        const pending = Object.assign({}, root.pendingTweaks);
        pending[key] = String(value);
        root.pendingTweaks = pending;

        tweakPushTimer.restart();
    }

    Timer {
        id: tweakPushTimer

        interval: 150
        onTriggered: {
            for (const key in root.pendingTweaks)
                Quickshell.execDetached(["desktop-tweak", "set", key, root.pendingTweaks[key]]);

            root.pendingTweaks = ({});
        }
    }

    FileView {
        id: tweaksFile

        path: `${Paths.stateDir}/desktop-tweaks`
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.adoptTweaks()
    }

    // WHAT IS PENDING WINS, KEY BY KEY -- it does not skip the whole file.
    // This used to return early while the push timer was running, which was
    // right when the settings window was the only writer: the file could only
    // be a moment behind our own values. It stopped being right when the
    // layout arrived, because `desktop-tweak layout next` writes the file
    // WITHOUT going through the timer, and a rotation landing inside the
    // 150ms after some other row was touched was thrown away -- the bar kept
    // showing the old layout until something else happened to change.
    //
    // Overlaying the pending keys keeps the original guarantee (a stepper
    // being held does not fight the file it is writing) without discarding
    // everything else the file has to say.
    function adoptTweaks(): void {
        const parsed = ({});

        for (const line of (tweaksFile.text() || "").split("\n")) {
            if (line.trim() === "")
                continue;

            // One tab, and split on the FIRST one only: a cursor theme name
            // is free text and nothing stops it containing another.
            const at = line.indexOf("\t");
            if (at < 0)
                continue;

            parsed[line.slice(0, at)] = line.slice(at + 1);
        }

        for (const key in root.pendingTweaks)
            parsed[key] = root.pendingTweaks[key];

        root.tweaks = parsed;
    }
}
