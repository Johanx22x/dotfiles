// A NumberBox with its spin buttons inline: a value between the two buttons that
// move it, in a field 32 tall.
//
// The arrows point sideways where Windows' point up and down, because the icon set
// has no chevron pointing up.

import QtQuick
import qs
import qs.components
import qs.themes.windows

Rectangle {
    id: root

    property string reading: ""
    property bool canLower: true
    property bool canRaise: true
    property real room: 0

    // What it needs to show all of the reading, whatever room it gets.
    readonly property real natural: Math.max(Fluent.numberBoxMinWidth,
        2 * Fluent.controlHeight + value.implicitWidth + 2 * Fluent.controlPaddingH)

    signal stepped(int direction)

    implicitWidth: Math.min(root.natural, root.room)
    implicitHeight: Fluent.controlHeight + 2
    radius: Fluent.controlRadius

    // The elevation border, which a Rectangle's own border cannot hold.
    gradient: Gradient {
        GradientStop { position: 0; color: Qt.rgba(1, 1, 1, Fluent.elevationRest) }
        GradientStop { position: 1; color: Qt.rgba(1, 1, 1, Fluent.elevationTop) }
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 1
        radius: Fluent.controlRadius - 1
        color: Theme.surfaceContainerHighest
    }

    StepperButton {
        id: lower

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        symbol: Icons.chevronLeft
        enabled: root.canLower
        onTriggered: root.stepped(-1)
    }

    Text {
        id: value

        anchors.left: lower.right
        anchors.right: raise.left
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        text: root.reading
        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        color: Theme.textOnSurface
    }

    StepperButton {
        id: raise

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        symbol: Icons.chevronRight
        enabled: root.canRaise
        onTriggered: root.stepped(1)
    }
}
