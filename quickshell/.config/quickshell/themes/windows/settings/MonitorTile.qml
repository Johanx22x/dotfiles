// One screen on the arrangement map. What it is saying is in its stroke: accent for
// the one with the keyboard, amber for one that has been moved and not applied. In
// the hand it dims, as anything pressed does in Windows.

import QtQuick
import qs
import qs.themes.windows

Rectangle {
    id: root

    property string name: ""
    property string size: ""
    property bool focused: false
    property bool moved: false
    property bool held: false

    radius: Fluent.controlRadius
    color: root.held ? Fluent.fillPress : Theme.surfaceContainerHighest
    border.width: 1
    border.color: root.moved ? Theme.warning : root.focused ? Theme.primary : Theme.outline

    Column {
        anchors.centerIn: parent
        width: parent.width - 2 * Fluent.textLeading

        // A tile can be smaller than a line of text, and then it says nothing.
        Text {
            width: parent.width
            visible: root.height >= Fluent.captionLine + 2 * Fluent.textLeading
            text: root.name
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Fluent.captionSize
            font.weight: Fluent.strongWeight
            color: Theme.textOnSurface
        }

        Text {
            width: parent.width
            visible: root.height >= 2 * Fluent.captionLine + 2 * Fluent.textLeading
            text: root.size
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Fluent.captionSize
            color: Theme.textOnSurfaceVariant
        }
    }
}
