// One entry of a list: what it is on the left; its state, its keys and its own buttons
// on the right.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.ListRow row

    readonly property bool hovered: root.row.interactive && over.hovered

    // Lists whose entries all come with the same picture, where it says nothing.
    readonly property var plain: [Icons.widgets, Icons.palette, Icons.gpu]
    readonly property string picture: root.plain.includes(root.row.glyph) ? "" : root.row.glyph
    readonly property bool ticked: root.row.glyph === Icons.checkboxOn

    // What a click would do, while the pointer is on an entry that is not the chosen one.
    readonly property bool offering: root.hovered && root.row.hoverMark !== ""
        && !root.row.selected && !root.row.busy
    readonly property string said: root.offering ? root.row.hoverMark
        : root.row.selected || root.row.busy || root.row.hoverMark === "" ? root.row.mark : ""

    // The chosen one is not faded: it cannot be chosen again, and it is still the answer.
    opacity: root.enabled || root.row.selected || root.row.busy ? 1 : 0.45

    implicitHeight: Math.max(root.row.compact ? 36 : 46,
        words.implicitHeight + (root.row.compact ? 14 : 20), end.implicitHeight + 12)

    HoverHandler {
        id: over
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        anchors.leftMargin: 4 + root.indent
        radius: 8
        visible: root.hovered
        color: Mac.film
    }

    MouseArea {
        anchors.fill: parent
        enabled: root.row.interactive
        onClicked: root.row.chosen()
    }

    Glyph {
        id: icon
        x: root.lead
        width: 20
        height: parent.height
        visible: root.picture !== ""
        text: root.picture
        color: root.ticked || root.row.selected ? Theme.primary : Mac.ink
    }

    Column {
        id: words

        x: root.lead + (icon.visible ? icon.width + 10 : 0)
        width: end.x - x - 14
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Label {
            width: parent.width
            text: root.row.label
            size: root.row.compact ? 13.5 : 14
            wrapMode: root.row.interactive ? Text.NoWrap : Text.Wrap
            elide: root.row.interactive ? Text.ElideRight : Text.ElideNone
        }

        Label {
            width: parent.width
            visible: text !== ""
            text: root.row.detail
            size: 12.5
            font.weight: Font.Normal
            lineHeight: 1.1
            color: Mac.dim
            wrapMode: Text.Wrap
            elide: Text.ElideNone
        }
    }

    Row {
        id: end

        x: root.width - width - root.pad
        anchors.verticalCenter: parent.verticalCenter
        spacing: 10

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.row.labelGlyph
            size: 13
            color: Mac.dim
        }

        Said {
            text: root.row.reading
            color: root.ink(root.row.readingTone, Mac.dim)
        }

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.row.markGlyph
            size: 14
            color: Mac.dim
        }

        Rectangle {
            readonly property color tone: root.ink(root.row.badgeTone, Mac.faint)

            anchors.verticalCenter: parent.verticalCenter
            width: badge.implicitWidth + 16
            height: badge.implicitHeight + 6
            radius: height / 2
            visible: root.row.badge !== ""
            color: Qt.alpha(tone, 0.16)

            Label {
                id: badge
                anchors.centerIn: parent
                text: root.row.badge
                size: 11.5
                color: parent.tone
            }
        }

        Said {
            // As wide as the longer of the two, so that nothing moves under the pointer.
            width: Math.max(resting.advanceWidth, offered.advanceWidth)
            visible: width > 0
            horizontalAlignment: Text.AlignRight
            elide: Text.ElideNone
            text: root.said

            TextMetrics {
                id: resting
                font.family: Theme.fontFamily
                font.pixelSize: Mac.px(13)
                text: root.row.mark
            }

            TextMetrics {
                id: offered
                font: resting.font
                text: root.row.hoverMark
            }
        }

        Spinner {
            anchors.verticalCenter: parent.verticalCenter
            running: root.row.busy
        }

        Symbol {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.selected && !root.ticked && !root.row.busy
            name: "check"
            size: 16
            weight: 2.4
            color: Theme.primary
        }

        KeyCaps {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.keys.length > 0
            keys: root.row.keys
        }

        Repeater {
            model: root.row.buttons

            Push {
                required property var modelData

                anchors.verticalCenter: parent?.verticalCenter
                entry: modelData
                onPressed: id => root.row.pressed(id)
            }
        }
    }

    component Said: Label {
        anchors.verticalCenter: parent?.verticalCenter
        visible: text !== ""
        size: 13
        font.weight: Font.Normal
        color: Mac.dim
    }
}
