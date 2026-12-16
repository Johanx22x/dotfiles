// The same item once per entry of a list, in the list's order.
//
//     Repeat {
//         model: Themes.available
//         key: "name"
//         ListRow {
//             required property var modelData
//             label: modelData.title
//         }
//     }
//
// What a Repeater is for things that are drawn, which these are not. `key` is the
// property that says two entries are the same one, so that a list read again keeps
// the rows it had; leave it out for plain strings and for objects that stay put.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import QtQml.Models

QtObject {
    id: root

    readonly property string kind: "repeat"

    property var model: []
    property string key: ""
    default property Component delegate

    property int revision: 0

    readonly property ScriptModel entries: ScriptModel {
        values: [...root.model]
        objectProp: root.key
    }

    // MOVING IS THE ONE CHANGE NOBODY ELSE REPORTS. An Instantiator says when it makes
    // or drops an object and nothing when it only puts them in another order, and
    // ScriptModel leaves an entry that moved holding the value it had before, even when
    // the new list says something else about it. One turn later, because the
    // Instantiator hears of the move after this does.
    readonly property Connections moves: Connections {
        target: root.entries

        function onRowsMoved(): void {
            Qt.callLater(root.settle);
        }
    }

    function settle(): void {
        const values = root.entries.values;
        for (let i = 0; i < root.maker.count; i++) {
            const object = root.maker.objectAt(i);
            if (object && root.key !== "" && object.modelData !== values[i])
                object.modelData = values[i];
        }
        root.revision++;
    }

    readonly property Instantiator maker: Instantiator {
        model: root.entries
        delegate: root.delegate

        onObjectAdded: root.revision++
        onObjectRemoved: root.revision++
    }

    readonly property var items: {
        void root.revision;
        const out = [];
        for (let i = 0; i < root.maker.count; i++) {
            const object = root.maker.objectAt(i);
            if (object)
                out.push(object);
        }
        return out;
    }
}
