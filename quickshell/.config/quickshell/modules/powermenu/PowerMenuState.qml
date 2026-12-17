// Whether the power menu is showing, and the two ways of asking for it.
//
// The state lives in a singleton rather than inside the menu window because
// the thing that opens it is somewhere else entirely: PowerButton sits in the
// bar, which is its own layer surface, and a keybind does not sit in the QML
// tree at all. Both need to reach the same boolean.
//
// The IpcHandler is what replaces the old script's `pgrep wofi` dance. That
// script had to guess whether the menu was already up by looking at the
// process list, kill it, and wait for the layer to be released. Here the menu
// IS the shell, so the keybind just toggles a property:
//
//   qs ipc call powermenu toggle
//
// See the SUPER + SHIFT + ESCAPE bind in hyprland.lua.
//
// MUTUAL EXCLUSION, WHICH THIS FILE USED TO BE THE ONE SURFACE WITHOUT. The
// power menu is one of the five that may not share the screen -- a fullscreen
// sheet on the Overlay layer holding an exclusive keyboard grab -- and until
// the rule was written in one place it was the only member nothing had wired
// up in both directions. Two sheets each carried a clause closing it, and
// nothing anywhere closed the bar's popout for it: SUPER + SHIFT + ESCAPE over
// an open dashboard left the panel up behind the menu, and left the string
// naming its bar set, so the follow-the-focus rule kept rebuilding it on each
// monitor the pointer crossed. That gap was older than either sheet. It is
// modules/Surfaces.qml now, and this file says nothing about it beyond the
// boolean below.
//
// DO NOT name an IPC function `show`. `qs ipc show` is a subcommand of the
// CLI, and `qs ipc call powermenu show` is swallowed by it: the listing of
// handlers is printed, the function is never called, and the exit status is
// 0. It looks exactly like a call that ran and did nothing. Toggle is the
// only verb this needs anyway.

pragma Singleton

import Quickshell
import Quickshell.Io
import qs

Singleton {
    id: root

    property bool isOpen: false

    function close(): void {
        root.isOpen = false;
    }

    function toggle(): void {
        root.isOpen = !root.isOpen;
    }

    // ---------------- The entries ----------------
    //
    // In order of how much they cost you. A surface reads this list rather than
    // spelling it out, so an action added here appears in every theme.
    //
    // `label` is a default: a theme that calls it something else looks its own
    // word up by `id`. `severity` is how bad a misclick is, and which colour
    // that deserves, if any, is the theme's answer.
    readonly property var actions: [
        { id: "logout", label: "Log out", glyph: Icons.logout, severity: "warning" },
        { id: "reboot", label: "Restart", glyph: Icons.restart, severity: "critical" },
        { id: "poweroff", label: "Shut down", glyph: Icons.power, severity: "critical" }
    ]

    function run(id: string): void {
        switch (id) {
        case "logout":   root.logout(); break;
        case "reboot":   root.reboot(); break;
        case "poweroff": root.poweroff(); break;
        default: console.warn(`PowerMenuState: no action called ${id}`);
        }
    }

    // Which entry the keyboard is on, -1 for none.
    //
    // NOTHING IS ARMED WHEN THE MENU OPENS, and that is the guard against an
    // accidental shutdown: Enter on a menu that preselected its first entry is a
    // logout nobody asked for. The first arrow key is what selects. It is here
    // so that no theme can get it wrong.
    property int selected: -1

    onIsOpenChanged: root.selected = -1

    // Wraps at both ends, and the first press from -1 enters from the end the
    // key points at.
    function step(delta: int): void {
        const count = root.actions.length;
        if (root.selected < 0)
            root.selected = delta > 0 ? 0 : count - 1;
        else
            root.selected = (root.selected + delta + count) % count;
    }

    function activate(): void {
        if (root.selected >= 0)
            root.run(root.actions[root.selected].id);
    }

    // ---------------- What the entries do ----------------
    //
    // Here and not in a theme: a theme decides how these look and where they sit, and none of that should be able to get a
    // shutdown wrong.
    //
    // EACH ONE CLOSES THE MENU FIRST. It should be gone before the session
    // starts coming down, or the last frame on screen is a half-dismissed sheet.

    // Through the compositor and not a command, because the right way to end a
    // session depends on what is drawing it: each backend asks its own first
    // and falls back to logind.
    function logout(): void {
        root.close();
        Compositor.logout();
    }

    function reboot(): void {
        root.close();
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function poweroff(): void {
        root.close();
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    IpcHandler {
        target: "powermenu"

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.close();
        }
    }
}
