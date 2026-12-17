// A line of buttons, with or without words beside them.

pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.settings.model as Model
import qs.themes.mac

Line {
    id: root

    required property Model.ButtonsRow row

    label: root.row.label
    hint: root.row.text
    hintInk: root.ink(root.row.tone, Mac.dim)
    wants: buttons.natural

    Flow {
        id: buttons

        // A Flow reports the width it was given, so what it would take in one line is
        // added up here.
        readonly property real natural: {
            let sum = -buttons.spacing;
            for (const child of buttons.children)
                if (child.implicitWidth > 0)
                    sum += child.implicitWidth + buttons.spacing;
            return Math.max(0, sum);
        }

        width: Math.min(buttons.natural, root.room)
        spacing: 8

        Repeater {
            model: root.row.buttons

            Push {
                required property var modelData

                entry: modelData
                onPressed: id => root.row.pressed(id)
            }
        }
    }
}
