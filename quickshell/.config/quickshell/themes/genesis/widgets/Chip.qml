// A small pill with a word in it, in three roles: a button, a badge that states
// something, and a key cap. Only the button answers the pointer.

import QtQuick
import qs

Rectangle {
    id: root

    // "button", "badge" or "key".
    property string role: "button"
    property string label: ""
    property string glyph: ""
    property bool filled: false
    property color accent: Theme.primary
    property color accentText: Theme.textOnPrimary

    // The colour of a badge.
    property color tone: Theme.textOnSurfaceVariant

    // What is added to the width of the label, both sides together. -1 is this
    // file's own. A list of shortcuts sets it, and the font, because it works out
    // how wide its column of keys is before any of them is drawn.
    property int padding: -1
    property var labelFont: null

    signal activated

    readonly property bool badge: root.role === "badge"
    readonly property bool key: root.role === "key"
    readonly property bool button: !root.badge && !root.key

    readonly property int pad: root.padding >= 0
        ? root.padding
        : root.badge ? 16 : Math.round(Theme.groupPadding * 2)

    readonly property bool hostFont: root.labelFont !== null

    property font ownFont
    ownFont.family: Theme.fontFamily
    ownFont.pointSize: root.badge ? Theme.fontSize - 3
        : root.key ? Theme.fontSize - 1.5
        : Theme.fontSize - 2
    ownFont.weight: root.badge ? Font.Bold
        : root.key ? Theme.fontWeight
        : root.filled ? Font.Bold : Theme.fontWeight

    implicitWidth: content.implicitWidth + root.pad
    implicitHeight: root.badge ? 20 : root.key ? 22 : 28

    radius: height / 2

    color: {
        if (root.badge)
            return Qt.alpha(root.tone, 0.16);

        if (root.key)
            return root.filled ? Theme.primaryContainer : Theme.surfaceContainerHighest;

        if (root.filled)
            return press.containsMouse ? Qt.lighter(root.accent, 1.15) : root.accent;

        return press.containsMouse ? Theme.surfaceContainerHigh : "transparent";
    }

    // The off state of a Button needs an edge: over the section's own surface an
    // unfilled pill of nearly the same tone reads as empty space rather than as
    // a control. A Badge is all edge -- that is what "tinted" means here -- and
    // a Key is a solid cap and has none.
    border.width: root.badge || (root.button && !root.filled) ? 1 : 0
    border.color: root.badge ? Qt.alpha(root.tone, 0.5) : Theme.outlineVariant

    // A Button's fill answers the pointer, so it moves at the interface's own
    // pace; the other two only ever change because the palette did, and
    // Theme's own roles are already animating underneath. Each role keeps the
    // duration its source had.
    Behavior on color {
        ColorAnimation { duration: root.button ? Theme.animDuration : Theme.recolorDuration }
    }

    Behavior on border.color {
        ColorAnimation { duration: root.button ? Theme.animDuration : Theme.recolorDuration }
    }

    opacity: root.enabled ? 1 : 0.35

    Behavior on opacity {
        NumberAnimation { duration: Theme.animDuration }
    }

    Row {
        id: content

        anchors.centerIn: parent
        spacing: 6

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.button && root.glyph !== ""
            text: root.glyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize - 1
            color: root.filled ? root.accentText : Theme.textOnSurfaceVariant

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }

        Text {
            id: label

            anchors.verticalCenter: parent.verticalCenter
            text: root.label

            font: root.hostFont ? root.labelFont : root.ownFont

            color: {
                if (root.badge)
                    return root.tone;

                if (root.key)
                    return root.filled ? Theme.textOnPrimaryContainer : Theme.textOnSurfaceVariant;

                return root.filled ? root.accentText : Theme.textOnSurfaceVariant;
            }

            Behavior on color {
                ColorAnimation { duration: root.button ? Theme.animDuration : Theme.recolorDuration }
            }
        }
    }

    MouseArea {
        id: press

        anchors.fill: parent

        enabled: root.enabled && root.button

        hoverEnabled: root.button
        cursorShape: root.button ? Qt.PointingHandCursor : Qt.ArrowCursor

        onClicked: root.activated()
    }
}
