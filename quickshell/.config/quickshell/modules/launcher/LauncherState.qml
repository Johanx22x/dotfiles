// What the launcher is showing, what is selected and what Enter does.
//
// A theme draws this and hands it the keys. It decides how the results are laid
// out, and so how far an arrow moves; everything else is the same whichever theme
// is on.
//
// THREE MODES, all of them filtered by `query`: applications, commands (the query
// starts with ">") and a picker, which a command or a shortcut opens and which is
// the clipboard history today.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs

Singleton {
    id: root

    property bool isOpen: false

    // ---------------- What is on it ----------------

    // What has been typed. A theme's input follows this and writes to it.
    property string query: ""

    // The picker that is open, or "".
    property string picker: ""

    readonly property string mode: root.picker !== "" ? root.picker
        : root.query.startsWith(">") ? "commands" : "apps"

    // What is listed, whichever mode it is. A view that draws only one kind of thing
    // takes that kind's own list below, which is empty in every other mode: a row
    // must never be handed something of another shape on the way out.
    readonly property var items: root.mode === "apps" ? root.apps
        : root.mode === "commands" ? root.commands : root.clipboard

    readonly property var commands: root.mode === "commands"
        ? Commands.search(root.query.slice(1)) : []
    readonly property var clipboard: root.mode === "clipboard"
        ? ClipboardHistory.search(root.query) : []

    readonly property int count: root.items.length

    property int selected: 0
    readonly property var current: root.items[root.selected] ?? null

    onQueryChanged: root.selected = 0
    onPickerChanged: root.selected = 0

    // Applications, best first: those whose name starts with what was typed, then
    // those that contain it, then those it only matches by description or keyword.
    readonly property var apps: {
        if (root.mode !== "apps")
            return [];

        const query = root.query.trim().toLowerCase();
        const named = DesktopEntries.applications.values.filter(e => !e.noDisplay && e.name);
        const byName = (a, b) => a.name.localeCompare(b.name);

        if (query === "")
            return named.sort(byName);

        function rank(entry: var): int {
            const name = entry.name.toLowerCase();
            if (name.startsWith(query))
                return 0;
            if (name.includes(query))
                return 1;
            const rest = [entry.genericName ?? "", ...(entry.keywords ?? [])].join(" ");
            return rest.toLowerCase().includes(query) ? 2 : -1;
        }

        return named.map(entry => ({ entry: entry, rank: rank(entry) }))
            .filter(scored => scored.rank >= 0)
            .sort((a, b) => a.rank - b.rank || byName(a.entry, b.entry))
            .map(scored => scored.entry);
    }

    // ---------------- Opening and closing ----------------

    onIsOpenChanged: {
        root.query = "";
        root.selected = 0;
        if (!root.isOpen)
            root.picker = "";
    }

    function open(): void {
        root.isOpen = true;
    }

    function close(): void {
        root.isOpen = false;
    }

    function toggle(): void {
        root.isOpen = !root.isOpen;
    }

    function openPicker(name: string): void {
        if (name === "clipboard")
            ClipboardHistory.refresh();
        root.picker = name;
        root.query = "";
        root.isOpen = true;
    }

    // The shortcut of a picker: away if it is up, and straight to it from anywhere
    // else in the launcher.
    function togglePicker(name: string): void {
        if (root.isOpen && root.picker === name)
            root.close();
        else
            root.openPicker(name);
    }

    // ---------------- Keys and pointer ----------------

    // The clipboard wraps and the others stop: sixty entries with the oldest at the
    // far end is a list worth reaching from both sides.
    function step(delta: int): void {
        if (root.count === 0)
            return;
        const next = root.selected + delta;
        if (root.picker !== "")
            root.selected = (next % root.count + root.count) % root.count;
        else if (next >= 0 && next < root.count)
            root.selected = next;
    }

    // MOVING THE POINTER SELECTS, BEING UNDER IT DOES NOT. The launcher opens, and
    // the list scrolls, beneath a pointer nobody touched, and either would steal the
    // selection from the keyboard. Call it from both onEntered and
    // onPositionChanged of a row.
    property point pointer: Qt.point(-1, -1)

    function hover(area: MouseArea, index: int): void {
        const at = area.mapToItem(null, area.mouseX, area.mouseY);
        const moved = root.pointer.x >= 0
            && (Math.abs(at.x - root.pointer.x) >= 1 || Math.abs(at.y - root.pointer.y) >= 1);
        root.pointer = at;
        if (moved)
            root.selected = index;
    }

    function activate(): void {
        const item = root.current;
        if (!item)
            return;

        switch (root.mode) {
        case "clipboard":
            root.close();
            Commands.restoreClipboard(item.id, item.preview);
            break;
        case "commands":
            if (item.picker !== "") {
                root.openPicker(item.picker);
                break;
            }
            root.close();
            Commands.run(item.id);
            break;
        default:
            root.launch(item);
        }
    }

    function activateAt(index: int): void {
        root.selected = index;
        root.activate();
    }

    // Escape: out of a picker first, and then out of the launcher.
    function back(): void {
        if (root.picker === "") {
            root.close();
            return;
        }
        root.picker = "";
        root.query = "";
    }

    // ---------------- Starting things ----------------

    function launch(entry: var): void {
        root.start(entry?.command, entry?.runInTerminal ?? false);
    }

    // One of an application's own actions, such as "New private window". The action
    // does not say whether it needs a terminal; the application it belongs to does.
    function launchAction(entry: var, action: var): void {
        root.start(action?.command, entry?.runInTerminal ?? false);
    }

    function start(command: var, terminal: bool): void {
        if (!command)
            return;
        root.close();
        if (terminal)
            Terminal.run(command);
        else
            Quickshell.execDetached(command);
    }

    IpcHandler {
        target: "launcher"

        function toggle(): void {
            root.toggle();
        }

        function open(): void {
            root.open();
        }

        function close(): void {
            root.close();
        }

        function clipboard(): void {
            root.togglePicker("clipboard");
        }
    }
}
