// The clipboard history, from cliphist: what is in the store, and how to find
// something in it. Which entry is selected and what choosing one does is
// LauncherState's, the same as for everything else the launcher shows.
//
// cliphist itself is the store, and the two `wl-paste --watch cliphist store`
// processes the compositor starts are what fill it.
//
// IMAGES CAN BE SHOWN AS IMAGES. `cliphist list` gives one line per entry,
// "<id>\t<preview>", and for anything binary the preview is a description
// rather than the content: "[[ binary data 7 KiB png 234x119 ]]". `isImage`
// says which entries those are, and ClipboardImage.qml next door decodes one.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Everything read last time, newest first: [{ id, preview, isImage }].
    property var entries: []

    readonly property string cacheDir: `${Quickshell.env("XDG_RUNTIME_DIR")}/quickshell-clipboard`

    // Read again on every opening: the store changes with every copy.
    function refresh(): void {
        lister.running = true;
    }

    // By the preview, because that is what can be seen and so what will be typed.
    // For an image that is cliphist's description, which makes "png" a usable
    // search.
    function search(query: string): var {
        const wanted = query.trim().toLowerCase();
        return wanted === "" ? root.entries
            : root.entries.filter(entry => entry.preview.toLowerCase().includes(wanted));
    }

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

                root.entries = parsed;
            }
        }
    }
}
