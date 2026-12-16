// A SettingsCard: a glyph in a column of its own, the name over its description,
// and whatever answers it at the right end.
//
// The numbers are the Community Toolkit's: 68 tall, 16 of padding, a 20 pixel
// glyph with 20 to the text. In an expander it is 52 tall, has no card of its own
// and a line above it. Like the toolkit's, it drops its control under the text
// when there is no room for both side by side.

import QtQuick
import qs
import qs.themes.windows

Drawing {
    id: root

    property string glyph: ""
    property string label: ""
    property string detail: ""
    property color detailInk: Theme.textOnSurfaceVariant

    // An InfoBar is a card tinted with the colour of what it says.
    property color tint: "transparent"
    readonly property bool tinted: root.tint.a > 0

    // Neither card nor padding: the control on its own.
    property bool bare: false

    // The whole card can be pressed. One that cannot may still light up, which is
    // what Windows does where there is a control in it.
    property bool pressable: false
    property bool lights: root.pressable

    // The width the control asks for. A control that adapts to `room` has to say
    // so itself, or the two would go round in circles.
    property real wants: slot.implicitWidth
    readonly property real room: root.worded && !root.stacked
        ? root.wants : Math.max(0, root.width - root.lead - root.trail)

    default property alias control: slot.data

    signal activated

    readonly property bool hovered: pointer.containsMouse
    readonly property bool held: pointer.pressed

    readonly property bool housed: !root.nested && !root.bare
    readonly property bool worded: root.label !== "" || root.detail !== ""
    readonly property real glyphRoom: Fluent.cardIconMax + Fluent.cardIconGap
    readonly property real lead: root.bare && !root.nested ? 0
        : Math.max(root.nested ? root.indent : Fluent.cardPadding,
            root.glyph !== "" ? Fluent.cardPadding + root.glyphRoom : 0)
    readonly property real trail: root.bare && !root.nested ? 0 : Fluent.cardPadding
    readonly property real padding: root.nested ? 8 : root.bare ? 4 : Fluent.cardPadding

    readonly property bool stacked: root.worded && root.wants > 0
        && root.lead + Fluent.cardLabelMinWidth + Fluent.cardActionGutter + root.wants + root.trail > root.width

    readonly property real content: root.stacked
        ? words.implicitHeight + Fluent.cardStackGap + slot.implicitHeight
        : Math.max(root.worded ? words.implicitHeight : 0, slot.implicitHeight)

    implicitHeight: Math.max(root.content + 2 * root.padding,
        root.nested ? Fluent.expanderChildHeight : root.bare ? 0 : Fluent.cardMinHeight)
        + (root.nested ? 0 : 2 * Fluent.cardGapInset)

    Plate {
        id: plate

        anchors.fill: parent
        anchors.topMargin: root.nested ? 0 : Fluent.cardGapInset
        anchors.bottomMargin: anchors.topMargin

        housed: root.housed
        hovered: root.lights && root.hovered
        pressed: root.pressable && root.held
        opacity: root.enabled ? 1 : Fluent.disabledOpacity

        Rectangle {
            anchors.fill: parent

            visible: root.tinted
            radius: plate.radius
            color: Qt.alpha(root.tint, Fluent.bannerTint)
            border.width: 1
            border.color: root.tint
        }

        Rectangle {
            width: parent.width
            height: 1

            visible: root.nested && !root.bare && root.before !== ""
            color: Qt.rgba(0, 0, 0, Fluent.cardStrokeAlpha)
        }

        // Under the control, which takes its own clicks.
        MouseArea {
            id: pointer

            anchors.fill: parent
            hoverEnabled: root.lights
            acceptedButtons: root.pressable ? Qt.LeftButton : Qt.NoButton
            onClicked: root.activated()
        }

        Text {
            x: Fluent.cardPadding
            y: root.stacked ? words.y + (words.implicitHeight - height) / 2 : (plate.height - height) / 2
            width: Fluent.cardIconMax
            horizontalAlignment: Text.AlignHCenter

            text: root.glyph
            font.family: Theme.fontFamily
            font.pointSize: Fluent.glyphSize
            color: root.tinted ? root.tint : Theme.textOnSurface
        }

        Column {
            id: words

            x: root.lead
            y: root.stacked ? root.padding : (plate.height - height) / 2
            width: Math.max(0, plate.width - root.lead - root.trail
                - (root.stacked || root.wants <= 0 ? 0 : root.wants + Fluent.cardActionGutter))
            visible: root.worded

            Text {
                width: parent.width
                visible: text !== ""
                text: root.label
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pointSize: Fluent.bodySize
                color: Theme.textOnSurface
            }

            Text {
                width: parent.width
                visible: text !== ""
                text: root.detail
                wrapMode: Text.Wrap
                font.family: Theme.fontFamily
                font.pointSize: Fluent.captionSize
                color: root.detailInk
            }
        }

        Row {
            id: slot

            x: root.stacked || !root.worded ? root.lead : plate.width - width - root.trail
            y: root.stacked ? plate.height - height - root.padding : (plate.height - height) / 2
            spacing: 8
        }
    }
}
