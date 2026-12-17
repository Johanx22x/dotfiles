// A paragraph under the cards it is about, in Caption. One that warns is an
// InfoBar, which is what Windows has for that.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows
import qs.themes.windows.settings

Drawing {
    id: root

    required property Model.Note row

    readonly property bool warns: root.row.tone === "warning" || root.row.tone === "critical"
    readonly property color ink: Inks.of(root.row.tone, Theme.textOnSurfaceVariant)
    readonly property real edge: root.nested ? root.indent : root.warns ? Fluent.cardPadding : 2

    implicitHeight: said.implicitHeight + 2 * said.y

    Plate {
        anchors.fill: parent
        anchors.topMargin: Fluent.cardGapInset
        anchors.bottomMargin: Fluent.cardGapInset
        visible: root.warns && !root.nested
        color: Qt.alpha(root.ink, Fluent.bannerTint)
        border.color: root.ink
    }

    Text {
        id: mark

        x: root.edge
        width: root.warns ? Fluent.cardIconMax : 0
        anchors.verticalCenter: parent.verticalCenter
        horizontalAlignment: Text.AlignHCenter
        visible: root.warns
        text: Icons.alert
        font.family: Theme.fontFamily
        font.pointSize: Fluent.glyphSmallSize
        color: root.ink
    }

    Text {
        id: said

        x: root.edge + (root.warns ? mark.width + Fluent.bannerPadding : 0)
        y: root.warns ? Fluent.controlPaddingH : 2 * Fluent.cardGapInset
        width: Math.max(0, root.width - x - (root.nested || root.warns ? Fluent.cardPadding : 2))
        text: root.row.text
        wrapMode: Text.Wrap
        font.family: Theme.fontFamily
        font.pointSize: Fluent.captionSize
        color: root.warns ? Theme.textOnSurface : root.ink
    }
}
