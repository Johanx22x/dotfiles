// One shortcut of the cheatsheet: its keys, right-aligned in a gutter, and what it does.

import QtQuick
import qs
import "../widgets"

Item {
    id: root

    required property var keys
    required property string label

    // The same for every row of a list, so that the descriptions line up.
    required property int gutterWidth
    required property int chipPadding
    required property int chipSpacing
    required property var chipFont
    required property int gap

    implicitHeight: 30

    Row {
        id: chipRow

        // The right edge of the chord sits on the right edge of the gutter,
        // and the chord runs left from there. With the row sized to its own
        // content the layout direction stops mattering, so the chord is drawn
        // in the order it arrives -- modifiers first, key last -- and there is
        // no reversed copy of the array to keep in step with an `index === 0`.
        x: root.gutterWidth - chipRow.width
        anchors.verticalCenter: parent.verticalCenter

        // THE THIRD NUMBER IN THE SHEET'S SUM, and it belongs to this Row
        // rather than to any one chip: `padding` and the face describe ONE cap,
        // and the spacing is the gap BETWEEN caps. The chip never sees it.
        spacing: root.chipSpacing

        Repeater {
            model: root.keys

            Chip {
                id: chip

                required property string modelData
                required property int index

                role: "key"

                label: chip.modelData

                filled: chip.index === root.keys.length - 1

                padding: root.chipPadding
                labelFont: root.chipFont
            }
        }
    }

    Text {
        anchors.left: parent.left
        anchors.leftMargin: root.gutterWidth + root.gap
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        text: root.label
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize
        font.weight: Theme.fontWeight
        color: Theme.textOnSurface

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }
}
