// One small button out of an item's list of them.

import QtQuick
import qs

Rectangle {
    id: root

    // { id, text, glyph, filled, danger, enabled }, all but the first optional.
    required property var entry

    readonly property bool usable: root.enabled && root.entry.enabled !== false
    readonly property bool lit: mouse.containsMouse && root.usable
    readonly property bool filled: root.entry.filled ?? false
    readonly property bool danger: root.entry.danger ?? false

    signal activated(string id)

    implicitWidth: row.implicitWidth + (row.wordless ? 8 : 18)
    implicitHeight: 24
    radius: height / 2

    color: root.filled ? (root.lit ? Qt.lighter(Theme.primary, 1.15) : Theme.primary)
        : !root.lit ? "transparent"
        : root.danger ? Theme.critical : Theme.surfaceContainerHighest
    border.width: root.filled || row.wordless ? 0 : 1
    border.color: root.lit && root.danger ? Theme.critical : Theme.outlineVariant
    opacity: root.usable ? 1 : 0.35

    readonly property color ink: root.filled ? Theme.textOnPrimary
        : root.lit && root.danger ? Theme.textOnCritical
        : Theme.textOnSurfaceVariant

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    Row {
        id: row

        readonly property bool wordless: !root.entry.text

        anchors.centerIn: parent
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.entry.glyph ?? ""
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize - 2
            color: root.ink
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.entry.text ?? ""
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            font.weight: root.filled ? Font.Bold : Theme.fontWeight
            color: root.ink
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        enabled: root.usable
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated(root.entry.id)
    }
}
