// THE CLIPBOARD HISTORY, which is what Windows opens on Win+V.
//
// A list of cards, one per entry, newest first. Windows draws it as a flyout
// of rounded tiles with the text or the image in each and a pin on hover; ours
// is the same list inside the search flyout, because that is the surface this
// shell puts pickers in.
//
// What the history IS -- the reading, the filter, the selection, the paste --
// lives in modules/launcher/ClipboardHistory.qml. Every pixel is here.

import QtQuick
import qs
import qs.components
import qs.modules.launcher
import qs.themes.windows

ClipboardHistory {
    id: root

    Text {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 12

        id: heading

        text: "Clipboard history"
        font.family: Theme.fontFamily
        font.pointSize: Fluent.captionSize
        font.weight: Fluent.strongWeight
        color: Theme.textOnSurface
    }

    ListView {
        id: history

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: heading.bottom
        anchors.bottom: parent.bottom
        anchors.topMargin: 8

        model: root.entries
        currentIndex: root.selected
        spacing: Fluent.clipboardGap
        clip: true

        // Short: the selection itself is instant, and a slow scroll behind it
        // is what makes holding an arrow key feel like the list is dragging.
        highlightMoveDuration: 90
        preferredHighlightBegin: 0
        preferredHighlightEnd: height
        highlightRangeMode: ListView.ApplyRange

        // A child declared inside a ListView is a child of the VIEW, not of
        // its contentItem -- QQuickListView overrides the default property
        // back to `data`, unlike a plain Flickable. So this is anchored to the
        // view and does not need to give back what the scroll took.
        ScrollBar {
            view: history

            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
        }

        delegate: Rectangle {
            id: card

            required property int index
            required property var modelData

            width: ListView.view.width - Fluent.scrollGutter
            height: Fluent.clipboardCardHeight
            radius: Fluent.controlRadius

            // Only the selected one is filled. Moving the pointer selects, so a
            // hover fill could only mark a card under a pointer that has not
            // moved, and that is not the one Enter would pick.
            color: card.ListView.isCurrentItem
                ? Theme.surfaceContainerHigh
                : Theme.surfaceContainer

            border.width: 1
            border.color: Theme.outlineVariant

            Rectangle {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                width: Fluent.indicatorWidth
                height: Fluent.indicatorHeight
                radius: Fluent.indicatorRadius
                visible: card.ListView.isCurrentItem
                color: Theme.primary
            }

            Text {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.verticalCenter: parent.verticalCenter

                // Two lines for text, one for the "binary data" description --
                // there is nothing more to read in that case.
                maximumLineCount: card.modelData.isImage ? 1 : 2
                wrapMode: Text.Wrap
                elide: Text.ElideRight

                text: card.modelData.preview
                font.family: Theme.fontFamily
                font.pointSize: Fluent.bodySize
                color: card.modelData.isImage
                    ? Theme.textOnSurfaceVariant
                    : Theme.textOnSurface
            }

            MouseArea {
                id: cardPointer

                anchors.fill: parent
                hoverEnabled: true

                onPositionChanged: root.hover(cardPointer, card.index)
                onClicked: {
                    root.selected = card.index;
                    root.activate();
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.count === 0
        text: root.allEntries.length === 0
            ? "Nothing has been copied yet"
            : `No clipboard entry matches "${root.filter}"`
        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        color: Theme.outline
    }
}
