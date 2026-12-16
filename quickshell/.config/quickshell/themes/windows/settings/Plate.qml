// The rectangle of a SettingsCard: ControlFillColorDefault at radius 4 under a
// one pixel stroke of black. Inside an expander there is no card, only the fill
// that the pointer brings.

import QtQuick
import qs.themes.windows

Rectangle {
    id: root

    property bool housed: true
    property bool hovered: false
    property bool pressed: false

    radius: Fluent.controlRadius
    border.width: root.housed ? 1 : 0
    border.color: Qt.rgba(0, 0, 0, Fluent.cardStrokeAlpha)

    color: root.pressed ? Fluent.fillPress
        : root.hovered ? Fluent.fillHover
        : root.housed ? Fluent.fillRest : "transparent"

    // SettingsCard is the one control whose fill fades.
    Behavior on color {
        ColorAnimation { duration: Fluent.fasterMs }
    }
}
