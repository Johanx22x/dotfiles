// WHAT THE CURRENT THEME CAN DO, AND THE ONE DOOR EVERY SHORTCUT COMES THROUGH.
//
// The theme has the say. The "actions" object of its manifest names each one it
// offers, with an optional "title" and "key",
//
// and the shortcuts are generated from that list by `desktop-binds`, for either
// compositor. So a theme with no dashboard has no dead key for one, and a theme
// with something nobody else has gets a key for it without a line of this file
// changing.
//
// An empty entry takes its title and its key from actions.json, which is where
// the usual ones are suggested so that the launcher stays on the same key from
// one theme to the next. A key chosen by hand with `desktop-binds set` wins over
// both, and a key the compositor's config already uses is never taken.
//
// THREE KINDS OF ACTION, and only the first is known here:
//   - the surfaces the core keeps the state of, in the switch below;
//   - a panel, which is any name with a PanelBinding on the bar;
//   - anything else, which the theme handles itself from `triggered`.
//
// WHAT DRAWS NOTHING IS NOT AN ACTION. Muting notifications, saving a replay and
// the volume keys work whatever the theme is, and stay in the compositor configs.
// So does the settings window, which is the way back out of a theme.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs.modules.cheatsheet
import qs.modules.launcher
import qs.modules.lock
import qs.modules.powermenu
import qs.modules.wallpaper

Singleton {
    id: root

    // Read by shell.qml to bring this singleton into existence at startup.
    readonly property bool armed: true

    // For an action that is neither of the first two kinds.
    signal triggered(string action)

    // Keys a theme asked for that something else already had:
    // [{ action, key, holder }].
    property var skipped: []

    function run(action: string): void {
        if (!Themes.offers(action)) {
            console.warn(`Actions: ${Themes.name} has no action called ${action}`);
            return;
        }

        switch (action) {
        case "launcher":   LauncherState.toggle(); break;
        case "clipboard":  LauncherState.togglePicker("clipboard"); break;
        case "powermenu":  PowerMenuState.toggle(); break;
        case "cheatsheet": CheatsheetState.toggle(); break;
        case "wallpaper":  WallpaperState.toggle(); break;
        case "lock":       LockState.lock(); break;
        default:
            if (Panels.canOpen(action))
                Panels.toggle(action);
            else
                root.triggered(action);
        }
    }

    IpcHandler {
        target: "action"

        function run(action: string): void {
            root.run(action);
        }

        function list(): string {
            return Object.keys(Themes.actions ?? {}).join("\n");
        }
    }

    // ---------------- The shortcuts ----------------

    // Once the manifests are read, and again on every theme change. The script
    // writes nothing and reloads nothing when the answer is the same as before.
    readonly property string wanted: Themes.actions === null ? "" : Themes.name

    onWantedChanged: root.write()
    Component.onCompleted: root.write()

    function write(): void {
        if (root.wanted === "" || writer.running)
            return;
        writer.theme = root.wanted;
        writer.running = true;
    }

    Process {
        id: writer

        property string theme: ""

        command: ["desktop-binds", "apply", writer.theme]
        stdout: StdioCollector {
            onStreamFinished: root.skipped = text.split("\n")
                .map(line => line.split("\t"))
                .filter(part => part[0] === "skipped")
                .map(part => ({ action: part[1], key: part[2], holder: part[3] }))
        }
        // A theme changed twice quickly: the second one is still to be written.
        onExited: if (root.wanted !== writer.theme)
            root.write()
    }
}
