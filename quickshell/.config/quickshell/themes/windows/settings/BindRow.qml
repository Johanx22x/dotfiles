// A shortcut: what it does, and its keys at the right end where a setting would
// have its control, or under it when there are too many to stand beside it.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows
import qs.themes.windows.settings

Strip {
    id: root

    required property Model.BindRow row

    readonly property real beside: root.width - root.lead - Fluent.cardPadding
        - caps.implicitWidth - Fluent.cardActionGutter
    readonly property bool stacked: root.beside < Fluent.cardLabelMinWidth

    lineHeight: (root.stacked ? words.implicitHeight + Fluent.textLeading + caps.implicitHeight
        : Math.max(caps.implicitHeight, words.implicitHeight)) + 2 * Fluent.textLeading

    Column {
        id: words

        y: root.stacked ? Fluent.textLeading : (parent.height - height) / 2
        width: root.stacked ? parent.width : root.beside

        Text {
            width: parent.width
            text: root.row.label
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pointSize: Fluent.bodySize
            color: Inks.of(root.row.tone, Theme.textOnSurface)
        }

        Text {
            width: parent.width
            visible: text !== ""
            text: root.row.note
            wrapMode: Text.Wrap
            font.family: Theme.fontFamily
            font.pointSize: Fluent.captionSize
            color: Theme.textOnSurfaceVariant
        }
    }

    KeyCaps {
        id: caps

        x: root.stacked ? 0 : parent.width - width
        y: root.stacked ? parent.height - height - Fluent.textLeading : (parent.height - height) / 2
        keys: root.row.keys
    }
}
