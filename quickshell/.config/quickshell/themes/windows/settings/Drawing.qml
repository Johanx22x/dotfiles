// What every drawing of an item starts from: it knows where it has been put.

import QtQuick

Item {
    id: root

    // The ItemDrawing that loaded it. Not typed: a file loaded by URL and one found
    // through an import do not agree on which type that is.
    property var place: null

    readonly property bool nested: root.place?.nested ?? false
    readonly property real indent: root.place?.indent ?? 0
    readonly property string before: root.place?.before ?? ""
    readonly property string after: root.place?.after ?? ""
}
