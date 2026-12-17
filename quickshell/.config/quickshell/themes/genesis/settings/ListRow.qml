// One entry of a list, with whatever it offers at the far end.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.genesis.settings
import "../widgets"

Rectangle {
    id: root

    required property Model.ListRow row

    // ---------------- The three things the shape turns on ----------------
    //
    // Read once, into locals with real types. Nothing below is a delegate, so
    // rule 1's checking reaches every one of these reads -- but they are read
    // eight or nine times each and a local `bool` says what it is.
    opacity: root.enabled || root.row.busy || root.selected ? 1 : 0.5

    readonly property bool compact: root.row.compact

    // The reading shape. See the two-shape note above.
    readonly property bool reading: !root.row.interactive

    readonly property bool selected: root.row.selected

    // Whether the mark on the left hangs from the top of the text or sits in
    // the middle of it. Static per row: `detail` and `interactive` are both
    // constants at every call site, so nothing here moves while the row is on
    // screen.
    readonly property bool topAligned: root.reading || root.row.detail !== ""

    implicitHeight: {
        if (root.compact)
            return 26;

        if (root.reading)
            return Math.max(Theme.groupHeight, column.implicitHeight + 14);

        return Math.max(32, column.implicitHeight + 12);
    }

    radius: root.compact ? height / 2 : Theme.groupRadius

    // Nothing at all for a reading: the MouseArea at the foot of this file has
    // hoverEnabled false there, so containsMouse never becomes true.
    color: press.containsMouse || root.row.busy ? Theme.surfaceContainerHigh : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    // ---------------- The mark on the left ----------------

    MouseArea {
        id: press

        anchors.fill: parent

        enabled: root.enabled && !root.reading

        hoverEnabled: !root.reading
        cursorShape: root.reading ? Qt.ArrowCursor : Qt.PointingHandCursor

        onClicked: root.row.chosen()
    }

    Text {
        id: glyph

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding

        // ONE OF THESE TWO IS ALWAYS undefined, which is how QML is told to
        // forget an anchor rather than to fight over one. See topAligned above
        // for which and why.
        anchors.top: root.topAligned ? column.top : undefined
        anchors.topMargin: 1
        anchors.verticalCenter: root.topAligned ? undefined : parent.verticalCenter

        visible: root.row.glyph !== ""
        text: root.row.glyph
        font.family: Theme.fontFamily

        // Body size when compact, icon size otherwise: the package list's mark
        // is a checkbox sitting beside text two points under the body, and at
        // icon size it out-weighs the name it belongs to.
        font.pointSize: root.compact ? Theme.fontSize : Theme.iconSize

        // The accent marks the one in use and nothing else, exactly as the
        // network list marks the connected network.
        color: root.selected ? Theme.primary : Theme.textOnSurfaceVariant

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }
    }

    // The other kind of mark: a state word in a pill instead of a picture. Only
    // the reading uses one today. It hangs from the top of the column always,
    // and two pixels down rather than the glyph's one, because a 20-pixel pill
    // and a line of type do not sit on the same top edge.
    Chip {
        id: badge

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.top: column.top
        anchors.topMargin: 2

        visible: root.row.badge !== ""
        role: "badge"

        label: root.row.badge
        tone: Tones.of(root.row.badgeTone)
    }

    // ---------------- The text ----------------

    Column {
        id: column

        // Whichever mark this row has. Both are anchored to this column's top,
        // and this column's top depends on its own height and its parent's --
        // never on theirs -- so there is no loop. InfoRow does the same.
        anchors.left: root.row.badge !== "" ? badge.right : glyph.right
        anchors.leftMargin: Theme.itemSpacing

        anchors.right: marks.left

        // THE GUTTER IS RESERVED BY THE PROPERTIES AND NOT BY THE DRAWN WIDTH.
        // `marks` is empty most of the time -- the word appears under the
        // pointer -- so a margin conditioned on its width would open and close
        // as the mouse moved and re-wrap the second line while somebody read
        // it. `row.marked` is constant. A row with no mark at all gets the full
        // width, which is what the check table had.
        anchors.rightMargin: marks.width > 0 ? Theme.itemSpacing : 0

        anchors.verticalCenter: parent.verticalCenter

        spacing: root.reading ? 3 : 2

        Text {
            width: parent.width
            visible: root.row.label !== ""
            text: root.row.label

            // See the two-shape note at the top of this file.
            wrapMode: root.reading ? Text.WordWrap : Text.NoWrap
            elide: root.reading ? Text.ElideNone : Text.ElideRight

            font.family: Theme.fontFamily
            font.pointSize: root.compact ? Theme.fontSize - 2 : Theme.fontSize

            // A compact row keeps one weight throughout. Ninety rows of which
            // some are bold is a list with a texture instead of a list.
            font.weight: root.compact
                ? Font.Normal
                : root.selected ? Font.Bold : Theme.fontWeight

            color: root.compact
                ? (root.selected ? Theme.textOnSurface : Theme.textOnSurfaceVariant)
                : (root.selected ? Theme.primary : Theme.textOnSurface)

            // The interface's own pace where this colour carries a choice
            // somebody just made, and the palette's where it only ever changes
            // because the wallpaper did. Each keeps what its source had.
            Behavior on color {
                ColorAnimation {
                    duration: root.compact || root.reading
                        ? Theme.recolorDuration
                        : Theme.animDuration
                }
            }
        }

        Text {
            width: parent.width
            visible: root.row.detail !== ""
            text: root.row.detail
            wrapMode: Text.WordWrap

            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            color: Theme.textOnSurfaceVariant

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }
    }

    // ---------------- The word on the right ----------------

    Row {
        id: marks

        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.labelGlyph !== ""
            text: root.row.labelGlyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            color: Theme.outline
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.reading !== ""
            text: root.row.reading
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            color: Tones.of(root.row.readingTone, Theme.outline)
        }

        Repeater {
            model: root.row.keys

            Chip {
                id: cap

                required property int index
                required property string modelData

                anchors.verticalCenter: parent?.verticalCenter
                role: "key"
                label: cap.modelData
                filled: cap.index === root.row.keys.length - 1
            }
        }

        Repeater {
            model: root.row.buttons

            Button {
                required property var modelData

                anchors.verticalCenter: parent?.verticalCenter
                entry: modelData
                onActivated: id => root.row.pressed(id)
            }
        }

        // Invisible children take no space in a Row, so this collapses to
        // nothing on a row that has no mark and none under the pointer -- which
        // is what the column's right anchor is measuring against.
        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.markGlyph !== ""
            text: root.row.markGlyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 1
            color: Theme.outline

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.selected && root.row.mark !== "" ? root.row.mark
                : root.row.busy ? root.row.mark
                : press.containsMouse && root.row.hoverMark !== "" ? root.row.hoverMark : root.row.hoverMark === "" ? root.row.mark : ""
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            color: Theme.outline

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }
    }

}
