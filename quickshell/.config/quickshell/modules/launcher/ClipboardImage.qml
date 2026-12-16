// One image out of the clipboard history, decoded to a file an Image can draw.
//
// LAZY, one process per row and started when the row is built, rather than one
// per entry in the store when the picker opens. `source` is empty until the
// decode has finished, and stays empty for an entry that is not an image.

import Quickshell.Io
import QtQuick

Process {
    id: root

    // One element of ClipboardHistory.entries, and the picker's cacheDir.
    required property var entry
    required property string cacheDir

    property url source: ""

    running: root.entry.isImage
    command: ["sh", "-c", `cliphist decode ${root.entry.id} > '${root.cacheDir}/${root.entry.id}'`]

    onExited: root.source = `file://${root.cacheDir}/${root.entry.id}`
}
