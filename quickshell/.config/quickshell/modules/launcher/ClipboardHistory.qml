// The clipboard history, from cliphist, without a pixel of it: what is in the
// store, which entry is selected, and what choosing one does.
//
// A theme's ClipboardPicker.qml is one of these with a list drawn inside it. It
// was a copy of all this in each theme, so a fix to how an entry is read had to
// be made once per theme, and getting a paste wrong is not a cosmetic bug.
//
// cliphist itself is the store, and the two `wl-paste --watch cliphist store`
// processes the compositor starts are what fill it.
//
// IMAGES CAN BE SHOWN AS IMAGES. `cliphist list` gives one line per entry,
// "<id>\t<preview>", and for anything binary the preview is a description
// rather than the content: "[[ binary data 7 KiB png 234x119 ]]". `isImage`
// says which entries those are, and ClipboardImage.qml next door decodes one.

import Quickshell
import Quickshell.Io
import QtQuick

Item {
    id: root

    // Which arrows walk this picker. The launcher reads it to know whether
    // to hand over the horizontal or the vertical step: a list and a strip
    // take the same move() but not the same keys.
    readonly property bool vertical: true

    // What the launcher's search box currently holds. Entering a picker
    // clears the box and re-points it here, so one field searches whatever is
    // on screen instead of each picker growing a second one.
    property string filter: ""

    property int selected: 0
    property var allEntries: []

    readonly property var entries: {
        const q = root.filter.trim().toLowerCase();
        if (q === "")
            return root.allEntries;

        // The preview is what the user can see, so it is what they will type
        // at. For an image that is cliphist's description -- "png 709x351" --
        // which makes "png" a usable filter for "show me the screenshots".
        return root.allEntries.filter(e => e.preview.toLowerCase().includes(q));
    }

    readonly property int count: root.entries.length

    // A new filter invalidates where the highlight was.
    onFilterChanged: root.selected = 0

    // Where decoded images land. Under XDG_RUNTIME_DIR because it is tmpfs:
    // these are throwaway copies of things already in the clipboard store,
    // and they should not survive a reboot.
    readonly property string cacheDir: `${Quickshell.env("XDG_RUNTIME_DIR")}/quickshell-clipboard`

    signal picked

    function move(delta: int): void {
        if (root.count === 0)
            return;

        // Wraps, like the wallpaper carousel: a list that stops silently
        // leaves the user pressing a key that does nothing.
        root.selected = (root.selected + delta + root.count) % root.count;
    }

    // Where the pointer last was, in this item's coordinates. Negative until
    // it has been seen at all.
    property point pointer: Qt.point(-1, -1)

    // THE POINTER SELECTS WHEN IT MOVES, not when a row arrives under it. The
    // list opens under a pointer that is standing still, and the arrow keys
    // scroll rows past it; both count as "entered", and taking the selection
    // from them meant Enter copied some older entry nobody had chosen.
    function hover(area: MouseArea, index: int): void {
        const at = area.mapToItem(root, area.mouseX, area.mouseY);
        const moved = root.pointer.x >= 0
            && (Math.abs(at.x - root.pointer.x) >= 1 || Math.abs(at.y - root.pointer.y) >= 1);

        root.pointer = Qt.point(at.x, at.y);
        if (moved)
            root.selected = index;
    }

    function activate(): void {
        const entry = root.entries[root.selected];
        if (!entry)
            return;

        Commands.restoreClipboard(entry.id, entry.preview);
        root.picked();
    }

    Component.onCompleted: lister.running = true

    Process {
        id: lister

        command: ["sh", "-c", `mkdir -p '${root.cacheDir}' && cliphist list`]

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = [];

                for (const line of text.split("\n")) {
                    if (line === "")
                        continue;

                    const tab = line.indexOf("\t");
                    if (tab < 0)
                        continue;

                    const id = line.slice(0, tab);
                    const preview = line.slice(tab + 1);

                    // The marker cliphist writes for anything it could not
                    // render as text, with the format named inside it.
                    const binary = preview.match(/^\[\[ binary data .* (png|jpe?g|webp|bmp|gif) /);

                    parsed.push({
                        id: id,
                        preview: preview,
                        isImage: binary !== null
                    });

                    // Capped. The store holds a couple of hundred entries and
                    // nobody scrolls that far to find a paste; past this the
                    // list is a memory cost with no reader.
                    if (parsed.length >= 60)
                        break;
                }

                root.allEntries = parsed;
            }
        }
    }
}
