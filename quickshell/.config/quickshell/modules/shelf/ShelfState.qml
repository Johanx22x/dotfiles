pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

// Files put aside for later. It holds paths and never the files: taking one off
// the shelf deletes nothing, and a file that is moved or deleted elsewhere
// leaves a row that opens nothing until it is taken off.
Singleton {
    id: root

    readonly property int limit: 12
    readonly property var files: (store.files ?? []).map(path => ({
        path: path,
        url: `file://${encodeURI(path).replace(/[#?]/g, encodeURIComponent)}`,
        name: path.split("/").pop(),
        image: /\.(png|jpe?g|webp|gif|bmp|svg|avif)$/i.test(path)
    }))
    readonly property int count: root.files.length

    // Takes what a drop carries, which is a list of URLs. Anything that is not
    // a local file is left out: there is nothing on disk to point at.
    function add(urls: var): void {
        const next = (store.files ?? []).slice();
        for (const url of urls) {
            const text = String(url);
            if (!text.startsWith("file://"))
                continue;
            let path = text.slice(7);
            try {
                path = decodeURIComponent(path);
            } catch (error) {
                continue;
            }
            if (!next.includes(path))
                next.push(path);
        }
        store.files = next.slice(-root.limit);
    }

    function remove(path: string): void {
        store.files = (store.files ?? []).filter(known => known !== path);
    }

    function clear(): void {
        store.files = [];
    }

    // Only an absolute path. add() never stores anything else, but shelf.json
    // is a file anyone can edit, and a row that starts with "-" would reach
    // xdg-open as an option instead of as a file.
    function open(path: string): void {
        if (!path.startsWith("/"))
            return;
        Quickshell.execDetached(["xdg-open", path]);
    }

    FileView {
        path: Quickshell.statePath("shelf.json")
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()
        onLoadFailed: writeAdapter()

        JsonAdapter {
            id: store

            property var files: []
        }
    }
}
