// A titled card around a group of rows.

import QtQuick
import qs
import qs.modules.settings.model as Model

Column {
    id: root

    required property Model.Section row

    spacing: Theme.itemSpacing

    // ---------------- The heading line ----------------
    //
    // One item so that the words and the chip share a line and the taller of
    // the two decides how tall it is. The chip's height is read even when it
    // is not shown, which is deliberate: a section that grows an action must
    // not grow a heading line as well.
    Item {
        width: root.width
        implicitHeight: Math.max(heading.implicitHeight, action.implicitHeight)

        Row {
            id: heading

            x: Theme.groupPadding
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.itemSpacing

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.row.glyph !== ""
                text: root.row.glyph
                font.family: Theme.fontFamily
                font.pointSize: Theme.iconSize
                // The accent is the heading's, and it is the only place it is
                // spoken for in this window: the rows below stay neutral so the
                // eye finds the section breaks first.
                color: Theme.primary

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: root.row.title
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize
                font.weight: Font.Bold
                color: Theme.primary

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }
        }

        Rectangle {
            id: action

            anchors.right: parent.right
            anchors.rightMargin: Theme.groupPadding
            anchors.verticalCenter: parent.verticalCenter

            visible: root.row.actionText !== "" || root.row.actionGlyph !== ""
            implicitWidth: actionRow.implicitWidth + Theme.groupPadding * 1.6
            implicitHeight: Theme.groupHeight - 12
            radius: height / 2

            color: actionMouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"
            border.width: 1
            border.color: Theme.outlineVariant

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }

            Row {
                id: actionRow

                anchors.centerIn: parent
                spacing: 6

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.row.actionGlyph !== ""
                    text: root.row.actionGlyph
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.iconSize - 2
                    color: actionMouse.containsMouse ? Theme.primary : Theme.textOnSurfaceVariant

                    Behavior on color {
                        ColorAnimation { duration: Theme.animDuration }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.row.actionText !== ""
                    text: root.row.actionText
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSize - 2
                    font.weight: Theme.fontWeight
                    color: actionMouse.containsMouse ? Theme.primary : Theme.textOnSurfaceVariant

                    Behavior on color {
                        ColorAnimation { duration: Theme.animDuration }
                    }
                }
            }

            MouseArea {
                id: actionMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.row.actionTriggered()
            }
        }
    }

    // ---------------- The card ----------------
    Rectangle {
        width: root.width
        implicitHeight: rows.implicitHeight + Theme.itemSpacing * 2

        radius: Theme.cardRadius
        color: Theme.surfaceContainer

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }

        ItemList {
            id: rows

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: 4
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            items: root.row.items
        }
    }
}
