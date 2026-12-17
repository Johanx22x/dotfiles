// A line that shares its card with the lines of the same kind around it, the way
// the specifications on Windows' About page share one. The first of a run rounds
// the top of the card and the last one the bottom.

import QtQuick
import qs.themes.windows

Drawing {
    id: root

    property real lineHeight: 0
    default property alias line: body.data

    readonly property bool opens: root.before !== (root.place?.entry.kind ?? "")
    readonly property bool closes: root.after !== (root.place?.entry.kind ?? "")
    readonly property real above: root.nested || !root.opens ? 0 : Fluent.cardGapInset
    readonly property real below: root.nested || !root.closes ? 0 : Fluent.cardGapInset
    readonly property real lead: root.nested ? root.indent : Fluent.cardPadding

    readonly property real topPad: root.opens ? Fluent.bannerPadding : 0
    readonly property real bottomPad: root.closes ? Fluent.bannerPadding : 0

    implicitHeight: root.above + root.topPad + root.lineHeight + root.bottomPad + root.below
    opacity: root.enabled ? 1 : Fluent.disabledOpacity

    Rectangle {
        anchors.fill: parent
        anchors.topMargin: root.above
        anchors.bottomMargin: root.below

        visible: !root.nested
        color: Fluent.fillRest
        topLeftRadius: root.opens ? Fluent.controlRadius : 0
        topRightRadius: topLeftRadius
        bottomLeftRadius: root.closes ? Fluent.controlRadius : 0
        bottomRightRadius: bottomLeftRadius
    }

    Item {
        id: body

        x: root.lead
        y: root.above + root.topPad
        width: Math.max(0, root.width - root.lead - Fluent.cardPadding)
        height: root.lineHeight
    }
}
