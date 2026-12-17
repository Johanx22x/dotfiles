// The common row: words on the left, the control on the right. A control too wide to
// leave the words room goes under them.

import QtQuick
import qs.themes.mac
import "../components"

Drawing {
    id: root

    property string label: ""
    property string hint: ""
    property color labelInk: Mac.ink
    property color hintInk: Mac.dim

    // The height of a row with one line of text.
    property int least: 46

    // What is left over and under the control, together.
    property int air: 12

    default property alias control: slot.data

    // For what has to be under the words and the control, such as a click on the whole row.
    property alias behind: under.data

    // The width the control would like, and the width it can have.
    property real wants: slot.implicitWidth
    readonly property bool worded: root.label !== "" || root.hint !== ""
    readonly property bool stacked: root.worded && root.wants > 0
        && root.lead + 160 + root.gap + root.wants + root.pad > root.width
    readonly property real room: Math.max(0, root.width - root.lead - root.pad)

    readonly property int gap: 20

    implicitHeight: Math.max(root.least, root.stacked ? words.implicitHeight + slot.implicitHeight + 34
        : Math.max(root.worded ? words.implicitHeight + (root.least < 46 ? 20 : 24) : 0, slot.implicitHeight + root.air))

    Item {
        id: under
        anchors.fill: parent
    }

    Column {
        id: words

        x: root.lead
        y: root.stacked ? 12 : (root.height - height) / 2
        width: root.stacked || root.wants <= 0 ? root.room : Math.max(0, root.room - root.wants - root.gap)
        visible: root.worded
        spacing: 2

        Label {
            width: parent.width
            visible: text !== ""
            text: root.label
            color: root.labelInk
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }

        Label {
            width: parent.width
            visible: text !== ""
            text: root.hint
            size: 12.5
            font.weight: Font.Normal
            lineHeight: 1.1
            color: root.hintInk
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }
    }

    Row {
        id: slot

        x: root.stacked ? root.lead : root.width - width - root.pad
        y: root.stacked ? root.height - height - 12 : (root.height - height) / 2
        spacing: 8
    }
}
