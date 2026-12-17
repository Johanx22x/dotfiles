// A titled stack of cards.
//
// Windows draws no card around a section: a heading in Body Strong, 30 above it
// and 6 under, and then one card per setting, four apart. The heading lines up
// with the edge of the cards and not with their text.

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model
import qs.themes.windows

Drawing {
    id: root

    required property Model.Section row

    readonly property bool acting: root.row.actionText !== "" || root.row.actionGlyph !== ""
    readonly property bool headed: root.row.title !== "" || root.acting

    implicitHeight: cards.y + cards.implicitHeight

    Text {
        anchors.left: parent.left
        anchors.right: action.left
        anchors.rightMargin: Fluent.cardIconGap
        anchors.verticalCenter: action.verticalCenter

        text: root.row.title
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        font.weight: Fluent.strongWeight
        color: Theme.textOnSurface
    }

    // Its height counts without the button too, so that every heading is as tall.
    Chip {
        id: action

        anchors.right: parent.right
        y: root.before === "" ? 0 : Fluent.sectionHeaderAbove - Fluent.sectionHeaderBelow
        opacity: root.acting ? 1 : 0
        enabled: root.acting
        label: root.row.actionText
        glyph: root.row.actionGlyph
        onActivated: root.row.actionTriggered()
    }

    ItemList {
        id: cards

        y: root.headed ? action.y + action.height + Fluent.sectionHeaderBelow
            : root.before === "" ? 0 : Fluent.cardPadding
        width: parent.width
        items: root.row.items
    }
}
