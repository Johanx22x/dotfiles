// One of a list of things: a device, a network, a package.
//
// Windows gives each of them a card, like it does for installed apps and paired
// devices, but a shorter one than a setting's. In an expander it is the rounded
// highlight of a ListView, set in from the edges. The chosen one has the fill of
// the pointer and the accent bar of the navigation pane.
//
// One that is only to be read takes no press and does not light up.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows
import qs.themes.windows.settings

Drawing {
    id: root

    required property Model.ListRow row

    readonly property bool compact: root.row.compact
    readonly property bool housed: !root.nested && !root.compact
    readonly property bool hovered: root.row.interactive && pointer.containsMouse
    readonly property bool offering: root.hovered && root.row.hoverMark !== ""
        && !root.row.busy && !(root.row.selected && root.row.mark !== "")
    readonly property bool marked: root.row.selected || root.row.busy || root.row.hoverMark === ""

    readonly property real inset: root.nested ? Fluent.textLeading : 0
    readonly property real glyphRoom: root.compact && !root.nested
        ? Fluent.navIcon + 8 : Fluent.cardIconMax + Fluent.cardIconGap
    readonly property real edge: root.compact && !root.nested ? Fluent.controlPaddingH : Fluent.cardPadding
    readonly property real lead: Math.max(root.nested ? root.indent : root.edge,
        root.row.glyph !== "" ? root.edge + root.glyphRoom : 0) - root.inset

    implicitHeight: Math.max(root.compact ? Fluent.controlHeight - 2 : Fluent.listRowHeight,
        Math.max(words.implicitHeight, end.implicitHeight) + (root.compact ? 8 : 16))
        + (root.housed ? 2 * Fluent.cardGapInset : 0)

    Plate {
        id: plate

        anchors.fill: parent
        anchors.leftMargin: root.inset
        anchors.rightMargin: root.inset
        anchors.topMargin: root.housed ? Fluent.cardGapInset : 0
        anchors.bottomMargin: anchors.topMargin

        housed: root.housed
        hovered: root.hovered || root.row.selected || root.row.busy
        pressed: pointer.pressed
        opacity: root.enabled || root.row.busy || root.row.selected ? 1 : Fluent.disabledOpacity

        MouseArea {
            id: pointer

            anchors.fill: parent
            visible: root.row.interactive
            hoverEnabled: true
            onClicked: root.row.chosen()
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Fluent.indicatorWidth
            height: Fluent.indicatorHeight
            radius: Fluent.indicatorRadius
            visible: root.row.selected
            color: Theme.primary
        }

        Text {
            x: root.edge - root.inset
            anchors.verticalCenter: parent.verticalCenter
            width: root.compact && !root.nested ? Fluent.navIcon : Fluent.cardIconMax
            horizontalAlignment: Text.AlignHCenter
            text: root.row.glyph
            font.family: Theme.fontFamily
            font.pointSize: root.compact ? Fluent.glyphSmallSize : Fluent.glyphSize
            color: Theme.textOnSurface
        }

        Text {
            id: badge

            x: root.lead
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.row.badge
            font.family: Theme.fontFamily
            font.pointSize: Fluent.captionSize
            font.weight: Fluent.strongWeight
            color: Inks.of(root.row.badgeTone, Theme.textOnSurfaceVariant)
        }

        Column {
            id: words

            anchors.left: parent.left
            anchors.leftMargin: root.lead + (badge.visible ? badge.implicitWidth + Fluent.controlPaddingH : 0)
            anchors.right: end.left
            anchors.rightMargin: end.width > 0 ? Fluent.controlPaddingH : 0
            anchors.verticalCenter: parent.verticalCenter

            Text {
                width: parent.width
                visible: text !== ""
                text: root.row.label
                // Something to read is read whole; a name is recognised by its start.
                wrapMode: root.row.interactive ? Text.NoWrap : Text.Wrap
                elide: root.row.interactive ? Text.ElideRight : Text.ElideNone
                font.family: Theme.fontFamily
                font.pointSize: root.compact && !root.nested ? Fluent.captionSize : Fluent.bodySize
                color: Theme.textOnSurface
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: root.row.detail
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pointSize: Fluent.captionSize
                color: Theme.textOnSurfaceVariant
            }
        }

        Row {
            id: end

            anchors.right: parent.right
            anchors.rightMargin: root.edge - root.inset
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            EndText {
                symbol: true
                text: root.row.labelGlyph
            }

            EndText {
                text: root.row.reading
                color: Inks.of(root.row.readingTone, Theme.textOnSurfaceVariant)
            }

            EndText {
                symbol: true
                text: root.row.markGlyph
            }

            EndText {
                // As wide as the longest it can say, so that the name beside it
                // keeps still when the pointer arrives.
                width: Math.max(resting.advanceWidth, offered.advanceWidth)
                visible: width > 0
                horizontalAlignment: Text.AlignRight
                text: root.offering ? offered.text : root.marked ? resting.text : ""
                color: root.row.selected ? Theme.primary : Theme.textOnSurfaceVariant
            }

            KeyCaps {
                anchors.verticalCenter: parent.verticalCenter
                visible: root.row.keys.length > 0
                keys: root.row.keys
            }

            Repeater {
                model: root.row.buttons

                Button {
                    required property var modelData

                    anchors.verticalCenter: parent?.verticalCenter
                    entry: modelData
                    onPressed: id => root.row.pressed(id)
                }
            }
        }

        BusyLine {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            running: root.row.busy
        }
    }

    TextMetrics {
        id: resting

        font.family: Theme.fontFamily
        font.pointSize: Fluent.captionSize
        text: root.row.mark
    }

    TextMetrics {
        id: offered

        font: resting.font
        text: root.row.hoverMark
    }

    component EndText: Text {
        property bool symbol: false

        anchors.verticalCenter: parent?.verticalCenter
        visible: text !== ""
        font.family: Theme.fontFamily
        font.pointSize: symbol ? Fluent.glyphSmallSize : Fluent.captionSize
        color: Theme.textOnSurfaceVariant
    }
}
