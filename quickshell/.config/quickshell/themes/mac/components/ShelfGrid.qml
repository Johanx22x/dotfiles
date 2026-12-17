pragma ComponentBehavior: Bound

import Quickshell.Widgets
import QtQuick
import qs
import qs.modules.shelf
import qs.themes.mac

// The files on the shelf and a place to drop more. Each one can be dragged out
// to another window, opened with a click, or taken off.
DropArea {
    id: root

    property int columns: 3
    property int limit: 8

    implicitHeight: grid.implicitHeight
    onDropped: drop => {
        ShelfState.add(drop.urls);
        drop.accept();
    }

    Grid {
        id: grid

        readonly property real cell: (root.width - (root.columns - 1) * 10) / root.columns

        columns: root.columns
        spacing: 10

        Repeater {
            model: ShelfState.files.slice(-root.limit)

            Item {
                id: file

                required property var modelData

                width: grid.cell
                height: picture.height + 22

                ClippingRectangle {
                    id: picture

                    width: parent.width
                    height: width * 0.75
                    radius: 12
                    color: pointer.containsMouse ? Mac.film3 : Mac.film2

                    Image {
                        anchors.fill: parent
                        visible: file.modelData.image
                        source: file.modelData.image ? file.modelData.url : ""
                        sourceSize.width: 240
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                    Symbol {
                        anchors.centerIn: parent
                        visible: !file.modelData.image
                        name: "file"
                        size: 24
                    }
                }
                Label {
                    anchors.bottom: parent.bottom
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: file.modelData.name
                    elide: Text.ElideMiddle
                    size: 12.5
                }

                Drag.active: pointer.drag.active
                Drag.dragType: Drag.Automatic
                Drag.supportedActions: Qt.CopyAction
                Drag.mimeData: ({ "text/uri-list": `${file.modelData.url}\r\n` })

                Item { id: carried }

                MouseArea {
                    id: pointer

                    anchors.fill: parent
                    hoverEnabled: true
                    drag.target: carried
                    onClicked: ShelfState.open(file.modelData.path)
                }
                RoundButton {
                    x: parent.width - 16
                    y: -8
                    width: 24
                    height: 24
                    visible: pointer.containsMouse || hovering.hovered
                    symbol: "close"
                    symbolSize: 11
                    fill: Theme.surfaceContainerHighest
                    hoverFill: Mac.red
                    onClicked: ShelfState.remove(file.modelData.path)

                    HoverHandler { id: hovering }
                }
            }
        }

        Item {
            width: grid.cell
            height: grid.cell * 0.75 + 22

            Dashes {
                width: parent.width
                height: grid.cell * 0.75
                radius: 12
                lit: root.containsDrag

                Symbol {
                    anchors.centerIn: parent
                    name: "plus"
                    size: 20
                    color: root.containsDrag ? Theme.primary : Mac.ink
                }
            }
            Label {
                anchors.bottom: parent.bottom
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Drop here"
                size: 12.5
                color: Mac.dim
            }
        }
    }
}
