pragma ComponentBehavior: Bound

import Quickshell.Widgets
import QtQuick
import qs.modules.shelf
import qs.themes.mac
import "../components"

// The last two files on the shelf, and the place to drop another.
Widget {
    id: root

    Label { id: title; text: "Shelf"; size: 13; font.weight: Font.DemiBold; color: Qt.rgba(1, 1, 1, 0.66) }
    Label { anchors.right: parent.right; text: ShelfState.count || "Empty"; size: 13; color: Qt.rgba(1, 1, 1, 0.66) }

    DropArea {
        id: drop

        anchors.top: title.bottom
        anchors.topMargin: 9
        anchors.bottom: parent.bottom
        width: parent.width
        onDropped: event => {
            ShelfState.add(event.urls);
            event.accept();
        }

        Row {
            id: row

            anchors.fill: parent
            spacing: 10

            readonly property real share: (width - 20) / 3

            Repeater {
                model: ShelfState.files.slice(-2)

                ClippingRectangle {
                    id: file

                    required property var modelData

                    width: row.share
                    height: row.height
                    radius: 12
                    color: Mac.film2

                    Image {
                        anchors.fill: parent
                        visible: file.modelData.image
                        source: file.modelData.image ? file.modelData.url : ""
                        sourceSize.width: 240
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    Symbol { anchors.centerIn: parent; visible: !file.modelData.image; name: "file"; size: 22 }
                    MouseArea { anchors.fill: parent; onClicked: ShelfState.open(file.modelData.path) }
                }
            }

            Dashes {
                width: row.share
                height: row.height
                lit: drop.containsDrag

                Symbol { anchors.centerIn: parent; name: "plus"; size: 20 }
            }
        }
    }
}
