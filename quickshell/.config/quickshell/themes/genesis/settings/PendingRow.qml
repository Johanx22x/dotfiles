// Something that is waiting for an answer, with the answers beside it.

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model

Item {
    id: root

    required property Model.PendingRow row

    implicitHeight: Theme.groupHeight

    Rectangle {
        anchors.fill: parent
        anchors.leftMargin: 4
        anchors.rightMargin: 4

        radius: Theme.groupRadius

        // The shell's amber, the same one the Wi-Fi hardware-switch line uses:
        // this is not an error, it is a state that is about to end by itself.
        color: Qt.alpha(Theme.warning, 0.16)
        border.width: 1
        border.color: Theme.warning

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: Theme.groupPadding
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.itemSpacing

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: Icons.timerSand
                font.family: Theme.fontFamily
                font.pointSize: Theme.iconSize
                color: Theme.warning

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }

            // THE QUESTION IS THE CALLER'S AND THE COUNTDOWN IS THIS FILE'S.
            // Both call sites end the same way -- "Reverting in 7s" -- and only
            // the question in front of it changes, so the sentence is assembled
            // once here rather than spelled out at each site.
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: `${root.row.question} Reverting in ${root.row.seconds}s`
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize - 1
                font.weight: Font.Bold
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
            spacing: Theme.itemSpacing

            Chip {
                anchors.verticalCenter: parent.verticalCenter
                label: "Keep"
                glyph: Icons.contentSave
                filled: true
                onActivated: root.row.kept()
            }

            Chip {
                anchors.verticalCenter: parent.verticalCenter
                label: "Revert now"
                onActivated: root.row.reverted()
            }
        }
    }
}
