// An entry of the navigation pane.
//
// The chosen one has the same fill as the one under the pointer, and what tells it
// apart is the 3 by 16 accent bar at its left edge. Windows has no third fill.
// The pill is 36 tall on a pitch of 40.

import QtQuick
import qs
import qs.themes.windows

Item {
    id: root

    property string glyph: ""
    property string label: ""
    property bool selected: false

    signal clicked

    implicitHeight: Fluent.navItemPitch

    NavPill {
        anchors.fill: parent
        anchors.topMargin: (Fluent.navItemPitch - Fluent.navItemHeight) / 2
        anchors.bottomMargin: anchors.topMargin
        selected: root.selected
        onClicked: root.clicked()

        Text {
            x: (Fluent.navIconColumn - Fluent.navIcon) / 2
            anchors.verticalCenter: parent.verticalCenter
            width: Fluent.navIcon
            horizontalAlignment: Text.AlignHCenter
            text: root.glyph
            font.family: Theme.fontFamily
            font.pointSize: Fluent.glyphSmallSize
            color: Theme.textOnSurface
        }

        Text {
            anchors.left: parent.left
            anchors.leftMargin: Fluent.navLabelLeft
            anchors.right: parent.right
            anchors.rightMargin: Fluent.cardPadding
            anchors.verticalCenter: parent.verticalCenter
            text: root.label
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Fluent.bodySize
            color: Theme.textOnSurface
        }
    }
}
