// Something to do, with what it is on the left and its button on the right.

import QtQuick
import qs
import qs.modules.settings.model as Model

Item {
    id: root

    required property Model.ActionRow row

    implicitHeight: Math.max(Theme.groupHeight, column.implicitHeight + 14)

    Text {
        id: mark

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.top: column.top
        anchors.topMargin: 1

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
        id: column

        anchors.left: mark.right
        anchors.leftMargin: Theme.itemSpacing
        anchors.right: action.left
        anchors.rightMargin: Theme.itemSpacing
        anchors.verticalCenter: parent.verticalCenter

        spacing: 3

        Text {
            width: parent.width
            visible: root.row.label !== ""
            text: root.row.label
            wrapMode: Text.WordWrap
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
            visible: root.row.description !== ""
            text: root.row.description
            wrapMode: Text.WordWrap
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            color: Theme.textOnSurfaceVariant

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }
    }

    Rectangle {
        id: action

        readonly property bool offered: root.row.actionText !== "" || root.row.actionGlyph !== ""

        visible: action.offered
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter

        implicitWidth: action.offered ? actionRow.implicitWidth + Theme.groupPadding * 2 : 0
        implicitHeight: Theme.groupHeight - 8
        radius: height / 2

        color: !root.row.actionEnabled ? "transparent"
            : actionMouse.containsMouse ? Theme.surfaceContainerHigh
            : "transparent"

        border.width: 1
        border.color: Theme.outlineVariant

        // The pill's own dim, and only the pill's. See the header: this is
        // `actionEnabled` and not `enabled`, and the sentence beside it must
        // stay readable while whatever it started is running.
        opacity: root.row.actionEnabled ? 1 : 0.4

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }

        Row {
            id: actionRow

            anchors.centerIn: parent
            spacing: Theme.itemSpacing - 3

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.row.actionGlyph !== ""
                text: root.row.actionGlyph
                font.family: Theme.fontFamily
                font.pointSize: Theme.iconSize - 1
                color: Theme.textOnSurfaceVariant

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.row.actionText
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize - 1
                font.weight: Theme.fontWeight
                color: Theme.textOnSurfaceVariant

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }
        }

        // THE ONLY MouseArea IN THIS FILE, and it is inside the pill. See the
        // header for why putting one across the row would break InfoRow's
        // promise as well as this one's.
        MouseArea {
            id: actionMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            enabled: root.row.actionEnabled
            onClicked: root.row.triggered()
        }
    }
}
