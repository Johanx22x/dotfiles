// A card with a line of buttons. With nothing to say beside them they stand on
// their own, at the left, where a page's own buttons go.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows.settings

Card {
    id: root

    required property Model.ButtonsRow row

    glyph: root.row.glyph
    label: root.row.label
    detail: root.row.text
    detailInk: Inks.of(root.row.tone, Theme.textOnSurfaceVariant)
    bare: !root.worded
    wants: line.natural

    Flow {
        id: line

        // Added up and not read off the Flow, whose width follows from this.
        readonly property real natural: {
            let sum = 0;
            for (const child of line.children)
                sum += child.implicitWidth > 0 ? child.implicitWidth + line.spacing : 0;
            return Math.max(0, sum - line.spacing);
        }

        width: Math.min(line.natural, root.room)
        spacing: 8

        Repeater {
            model: root.row.buttons

            Button {
                required property var modelData

                entry: modelData
                onPressed: id => root.row.pressed(id)
            }
        }
    }
}
