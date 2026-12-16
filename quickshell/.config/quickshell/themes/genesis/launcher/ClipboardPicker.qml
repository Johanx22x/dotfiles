// Clipboard history, as a list of rows.
//
// What the history IS lives in modules/launcher/ClipboardHistory.qml; this file
// draws it. Images are drawn as images, which is the thing you most often want
// back: a screenshot.

import QtQuick
import qs
import qs.components
import qs.modules.launcher

ClipboardHistory {
    id: root

    readonly property int rowHeight: 56
    readonly property int visibleRows: 7

    implicitHeight: visibleRows * rowHeight

    ListView {
        id: history

        anchors.fill: parent

        model: root.entries
        currentIndex: root.selected
        spacing: 2
        clip: true

        // Short: the selection itself is instant, and a slow scroll behind it
        // is what makes holding an arrow key feel like the list is dragging.
        highlightMoveDuration: 90
        preferredHighlightBegin: 0
        preferredHighlightEnd: height
        highlightRangeMode: ListView.ApplyRange

        // Seven rows of up to sixty, and the selection WRAPS: arrow up from the
        // first entry lands on the sixtieth with nothing on screen saying the
        // list went anywhere. This is the only thing here that says how much of
        // the history is off the top and the bottom.
        //
        // Anchored, and to this ListView itself. A child declared inside a
        // ListView or a GridView is a child of the VIEW, not of its
        // contentItem -- QQuickListView overrides the default property back to
        // `data`, unlike a plain Flickable, which sends children to the thing
        // that scrolls. So the `y: history.contentY` this used to carry was
        // never giving back what the scroll took: nothing had taken anything,
        // and it pushed the bar down the full scroll instead, out through the
        // clip and off the list after one row.
        //
        // Hard against the right edge, in the groupPadding the row labels
        // already keep clear before they elide.
        ScrollBar {
            view: history

            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
        }

        delegate: Rectangle {
            id: row

            required property int index
            required property var modelData

            width: ListView.view.width
            height: root.rowHeight
            radius: Theme.cardRadius - 6

            // No hover fill of its own: moving the pointer selects, so the only
            // row it could mark is one under a pointer that has not moved, and
            // that is a second highlight on a row Enter would not pick.
            color: row.index === root.selected ? Qt.alpha(Theme.primary, 0.18) : "transparent"

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }

            ClipboardImage {
                id: decoded

                entry: row.modelData
                cacheDir: root.cacheDir
            }

            Image {
                id: thumbnail

                anchors.left: parent.left
                anchors.leftMargin: Theme.groupPadding
                anchors.verticalCenter: parent.verticalCenter

                width: 76
                height: 42

                source: decoded.source
                visible: row.modelData.isImage && status === Image.Ready
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: width
                sourceSize.height: height
                asynchronous: true
                smooth: true
            }

            // Stands in while the decode is still running, so the row does not
            // change width under the pointer when the image lands.
            Text {
                anchors.left: parent.left
                anchors.leftMargin: Theme.groupPadding
                anchors.verticalCenter: parent.verticalCenter

                visible: row.modelData.isImage && !thumbnail.visible
                text: Icons.image
                font.family: Theme.fontFamily
                font.pointSize: Theme.iconSize
                color: Theme.outline
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: row.modelData.isImage ? Theme.groupPadding + 76 + Theme.itemSpacing : Theme.groupPadding + 4
                anchors.right: parent.right
                anchors.rightMargin: Theme.groupPadding
                anchors.verticalCenter: parent.verticalCenter

                text: row.modelData.isImage
                    // The size and dimensions out of cliphist's own
                    // description, without the brackets around them.
                    ? row.modelData.preview.replace(/^\[\[ binary data /, "").replace(/ \]\]$/, "")
                    : row.modelData.preview

                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize
                font.weight: Theme.fontWeight
                color: row.modelData.isImage ? Theme.textOnSurfaceVariant : Theme.textOnSurface
            }

            MouseArea {
                id: rowMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onPositionChanged: root.hover(rowMouse, row.index)
                onClicked: {
                    root.selected = row.index;
                    root.activate();
                }
            }
        }
    }
}
