pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.themes.mac
import "../components"

// A heading and its shortcuts, each with its keys drawn as caps.
Column {
    id: root

    required property var group
    required property int rowHeight
    required property int headingHeight

    Label {
        width: parent.width
        height: root.headingHeight
        topPadding: 14
        bottomPadding: 4
        text: root.group.name
        size: 13
        font.weight: Font.DemiBold
        color: Theme.primary
    }

    Repeater {
        model: root.group.binds

        Item {
            id: row

            required property var modelData

            width: root.width
            height: Math.max(root.rowHeight, what.implicitHeight + 8)

            Label {
                id: what

                anchors.left: parent.left
                anchors.right: caps.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: row.modelData.text
                size: 13.5
                wrapMode: Text.WordWrap
            }

            Row {
                id: caps

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4

                Repeater {
                    model: row.modelData.keys

                    Rectangle {
                        id: cap

                        required property string modelData

                        width: Math.max(Mac.px(22), key.implicitWidth + 12)
                        height: Mac.px(22)
                        radius: 6
                        color: Mac.film2

                        Rectangle {
                            x: 3
                            y: parent.height - 1
                            width: parent.width - 6
                            height: 1
                            color: Qt.rgba(0, 0, 0, 0.4)
                        }

                        Label {
                            id: key

                            anchors.centerIn: parent
                            text: cap.modelData
                            size: 12
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
