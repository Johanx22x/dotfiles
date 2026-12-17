// The compositor's binds, turned into something a person can read.
//
// A compositor backend answers with keysyms and a category. Every surface that
// lists binds then needs the same three things: a name for the key under your
// finger, the order the categories go in, and the binds grouped that way. Those
// were written out three times, once per theme's cheatsheet and once in the
// settings window, with nothing holding the copies together.
//
// WHAT IS NOT HERE: how many columns there are, how wide the key gutter is, what
// a chip looks like. Those are measured in a theme's own font and belong to it.

pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    id: root

    // Whether this compositor can be asked for its binds at all. A surface that
    // lists them says so instead of drawing an empty list.
    readonly property bool available: Compositor.can("bindsIntrospection")

    // Re-read on every open: a config reload between two openings is exactly
    // the case a cached list gets wrong. Guarded, because where the compositor
    // cannot be asked the query would spawn a process only to fail.
    function refresh(): void {
        if (root.available)
            Compositor.refreshBinds();
    }

    // ---------------- Names ----------------

    // The compositors report xkb keysyms and mouse codes. Left alone they read
    // like config rather than like the key under your finger.
    readonly property var keyNames: ({
        "RETURN": "Enter",
        "SPACE": "Space",
        "ESCAPE": "Esc",
        "slash": "/",
        "left": "←",
        "right": "→",
        "up": "↑",
        "down": "↓",
        "mouse_up": "Scroll ↑",
        "mouse_down": "Scroll ↓",
        "mouse:272": "LMB",
        "mouse:273": "RMB",
        "XF86AudioRaiseVolume": "Vol +",
        "XF86AudioLowerVolume": "Vol −",
        "XF86AudioMute": "Mute",
        "XF86AudioMicMute": "Mic mute",
        "XF86AudioNext": "Next",
        "XF86AudioPrev": "Prev",
        "XF86AudioPlay": "Play",
        "XF86AudioPause": "Pause",
        "XF86MonBrightnessUp": "Bright +",
        "XF86MonBrightnessDown": "Bright −"
    })

    // The fallback strips the XF86 prefix rather than printing it: an unmapped
    // media key reads better as "AudioStop" than as the whole keysym.
    function keyName(key: string): string {
        return root.keyNames[key] ?? (key.startsWith("XF86") ? key.slice(4) : key);
    }

    // ---------------- Order ----------------

    // Roughly how often you reach for them, with the shell's own controls last.
    // A category not named here still appears, after these, in the order the
    // compositor reported it, so a new one is never silently dropped.
    readonly property var categoryOrder: [
        "Apps", "Windows", "Workspaces", "Capture", "Look", "Media", "Input", "Shell"
    ]

    // What a backend files a bind under when nobody wrote a description for it.
    readonly property string undescribedCategory: "Undescribed"

    // `arrival` is a snapshot taken before the sort: reading a name's position
    // in the very array being sorted answers differently halfway through.
    function rank(name: string, arrival: var): int {
        // Last, whatever else there is. It is the group you go to on purpose,
        // and it is a third of the list.
        if (name === root.undescribedCategory)
            return 1000;

        const at = root.categoryOrder.indexOf(name);
        return at < 0 ? root.categoryOrder.length + arrival.indexOf(name) : at;
    }

    // Any list of entries, as [{ name, binds: [entry, ...] }, ...] in display
    // order. Public, because a filtered list is grouped exactly the same way.
    function group(entries: var): var {
        const byName = {};
        const seen = [];

        for (const entry of entries) {
            if (!byName[entry.category]) {
                byName[entry.category] = { name: entry.category, binds: [] };
                seen.push(entry.category);
            }
            byName[entry.category].binds.push(entry);
        }

        const arrival = seen.slice();
        seen.sort((a, b) => root.rank(a, arrival) - root.rank(b, arrival));
        return seen.map(name => byName[name]);
    }

    // ---------------- The lists ----------------

    // One record per bind, described or not, in the order the compositor
    // reported them.
    //
    // `chordId` IS MEANT TO COLLIDE, which is the opposite of what a row id
    // usually is: two binds that answer the same keystroke share one. The
    // reasoning about what is in it and what is left out is in KeybindsPage.qml,
    // beside the conflict list that is built from it. NUL separates the fields
    // so that a submap named after a chord cannot fake a match.
    readonly property var entries: Compositor.binds.map(bind => ({
        keys: bind.keys.map(key => root.keyName(key)),
        category: bind.category,
        text: bind.description,
        described: bind.described,
        submap: bind.submap,
        nonConsuming: bind.nonConsuming,
        release: bind.release,
        chordId: `${bind.submap}\u0000${bind.release ? "up" : "down"}\u0000${bind.keys.join("+").toLowerCase()}`,
        search: `${bind.keys.join(" ")} ${bind.category} ${bind.description}`.toLowerCase()
    }))

    // What a cheatsheet shows: only what carries a description. A dedicated key
    // prints its own function on the keycap, and a row saying the volume key
    // changes the volume is one nobody would go looking for.
    readonly property var groups: root.group(root.entries.filter(entry => entry.described))
}
