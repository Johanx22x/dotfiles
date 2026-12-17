// A name and what it is, as on Windows' About page: the name in grey, the value in
// white, neither of them heavier, and no line between one and the next.
//
// Windows starts every value at the same place. A row cannot see how wide the
// names of the others are, so here they end at the same place instead.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows
import qs.themes.windows.settings

Strip {
    id: root

    required property Model.Reading row

    lineHeight: Fluent.bodyLine + 2 * Fluent.textLeading

    Text {
        id: name

        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, parent.width / 2)
        text: root.row.label
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        color: Theme.textOnSurfaceVariant
    }

    Text {
        anchors.left: name.right
        anchors.leftMargin: Fluent.cardPadding
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignRight
        text: root.row.value
        // Both ends of a serial or a path say more than its middle.
        elide: Text.ElideMiddle
        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        color: Inks.of(root.row.tone, Theme.textOnSurface)
    }
}
