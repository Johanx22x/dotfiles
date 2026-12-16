
import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model

Rectangle {
    id: root

    required property Model.CycleRow row

    implicitHeight: Theme.groupHeight

    radius: Theme.groupRadius
    color: cycleMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    opacity: root.enabled ? 1 : 0.4

    // Hover on the whole row, like StepperRow: the row is one object and
    // lights up as one. It takes no clicks -- see the header.
    MouseArea {
        id: cycleMouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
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

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.label
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: Theme.textOnSurface

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }
    }

    Row {
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding - 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        StepperButton {
            anchors.verticalCenter: parent.verticalCenter
            symbol: Icons.chevronLeft
            enabled: root.enabled
            onTriggered: root.row.stepped(-1)
        }

        // FIXED WIDTH, for the reason StepperRow's number is: the buttons
        // sit either side of it, and without this they would jump every
        // time the text went from "800 × 600 · 60 Hz" to
        // "2560 × 1440 · 165 Hz".
        //
        // OUTRIGHT AND NOT A FLOOR, where StepperRow's number is a floor. That
        // difference is not an oversight either way: a stepper's suffix can be
        // longer than its box and growing moves two buttons on one row, while
        // everything this row ever holds is a mode line or a scale and the
        // longest of them fits. A mode longer than 168 pixels elides; it does
        // not push the chevrons apart.
        Text {
            anchors.verticalCenter: parent.verticalCenter
            width: 168
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight

            text: root.row.value
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 1
            font.weight: Font.Bold
            color: Theme.textOnSurface

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }

        StepperButton {
            anchors.verticalCenter: parent.verticalCenter
            symbol: Icons.chevronRight
            enabled: root.enabled
            onTriggered: root.row.stepped(1)
        }
    }
}
