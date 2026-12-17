// A card with a ToggleSwitch, pressed anywhere on it.
//
// The switch is ToggleSwitch_themeresources.xaml: a track of 40 by 20 and a knob
// that is 12 at rest, 14 under the pointer and 17 by 14 while held. The knob is
// black when it is on, because the accent of dark mode is a light one. The word
// beside it is Windows' too.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows

Card {
    id: root

    required property Model.ToggleRow row

    glyph: root.row.glyph
    label: root.row.label
    detail: root.row.description
    pressable: true
    onActivated: root.row.toggled(!root.row.checked)

    Text {
        anchors.verticalCenter: parent.verticalCenter
        rightPadding: Fluent.switchLabelGap - 8
        text: root.row.checked ? "On" : "Off"
        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        color: Theme.textOnSurface
    }

    Rectangle {
        id: track

        anchors.verticalCenter: parent.verticalCenter
        width: Fluent.switchTrackWidth
        height: Fluent.switchTrackHeight
        radius: height / 2
        color: root.row.checked ? Theme.primary : Theme.surfaceContainerHighest
        border.width: root.row.checked ? 0 : 1
        border.color: Theme.outline

        Rectangle {
            // It grows around its centre, and the centre is what travels.
            readonly property real centre: root.row.checked ? track.width - track.height / 2 : track.height / 2

            x: centre - width / 2
            anchors.verticalCenter: parent.verticalCenter
            width: root.held ? Fluent.switchThumbPressWidth
                : root.hovered ? Fluent.switchThumbHover : Fluent.switchThumbRest
            height: root.held || root.hovered ? Fluent.switchThumbHover : Fluent.switchThumbRest
            radius: height / 2
            color: root.row.checked ? Theme.textOnPrimary : Theme.textOnSurface

            Behavior on x {
                NumberAnimation {
                    duration: Fluent.fastMs
                    easing.type: Easing.Bezier
                    easing.bezierCurve: Fluent.easeOut
                }
            }
        }
    }
}
