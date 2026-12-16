// One shortcut of the cheatsheet: its keys, right-aligned in a gutter, and what it does.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.themes.windows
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

    // Hoisted for the delegate. See the header.

    implicitHeight: Math.max(chips.implicitHeight, description.implicitHeight) + 2 * Fluent.textLeading

    opacity: root.enabled ? 1 : Fluent.disabledOpacity

    Item {
        id: gutter

        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        width: root.gutterWidth

        Row {
            id: chips

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            spacing: root.chipSpacing

            Repeater {
                model: root.keys

                Chip {
                    id: chip

                    required property string modelData
                    required property int index

                    anchors.verticalCenter: parent.verticalCenter

                    role: "key"
                    label: chip.modelData
                    filled: chip.index === root.keys.length - 1

                    padding: root.chipPadding
                    labelFont: root.chipFont
                }
            }
        }
    }

    Text {
        id: description

        anchors.left: gutter.right
        anchors.leftMargin: root.gap
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        text: root.label
        elide: Text.ElideRight

        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        font.weight: Fluent.normalWeight
        color: Theme.textOnSurface
    }
}
