// An on and off switch. The whole row is the target, not just the 42 pixels of switch.

import QtQuick
import qs
import qs.modules.settings.model as Model

Rectangle {
    id: root

    required property Model.ToggleRow row

    implicitHeight: Math.max(Theme.groupHeight, words.implicitHeight + 12)

    radius: Theme.groupRadius
    color: mouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    opacity: root.enabled ? 1 : 0.4

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.right: track.left
        anchors.rightMargin: Theme.itemSpacing
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.itemSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.glyph !== ""
            text: root.row.glyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: Theme.textOnSurfaceVariant

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }

        Column {
            id: words

            width: parent.width - x
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2

            Text {
                width: parent.width
                elide: Text.ElideRight
                text: root.row.label
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize
                font.weight: Theme.fontWeight
                color: Theme.textOnSurface

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }

            Text {
                width: parent.width
                visible: text !== ""
                wrapMode: Text.WordWrap
                text: root.row.description
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize - 1
                color: Theme.textOnSurfaceVariant
            }
        }
    }

    // ---------------- The switch ----------------
    //
    // Hand-built rather than QtQuick.Controls' Switch: nothing else in this
    // shell imports Controls, and a Controls widget would arrive with its own
    // style, its own metrics and its own idea of the palette, none of which
    // are Theme's. Twenty lines is cheaper than reconciling that.
    Rectangle {
        id: track

        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter

        width: 42
        height: 22
        radius: height / 2

        color: root.row.checked ? Theme.primary : Theme.surfaceContainerHighest

        // The off state needs an edge: over the section's own surface an
        // unfilled track of nearly the same tone reads as empty space rather
        // than as a control that is switched off.
        border.width: root.row.checked ? 0 : 1
        border.color: Theme.outlineVariant

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }

        Rectangle {
            id: knob

            width: 16
            height: 16
            radius: height / 2
            anchors.verticalCenter: parent.verticalCenter

            x: root.row.checked ? track.width - width - 3 : 3
            color: root.row.checked ? Theme.textOnPrimary : Theme.textOnSurfaceVariant

            Behavior on x {
                NumberAnimation { duration: Theme.animDuration; easing.type: Easing.OutCubic }
            }

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        enabled: root.enabled
        onClicked: root.row.toggled(!root.row.checked)
    }
}
