// A small pill with a word in it, in three roles: a button, a badge that states
// something, and a key cap. Only the button answers the pointer.

import QtQuick
import qs
import qs.themes.windows

Item {
    id: root

    // "button", "badge" or "key".
    property string role: "button"
    property string label: ""
    property string glyph: ""
    property bool filled: false
    property color accent: Theme.primary
    property color accentText: Theme.textOnPrimary

    // The colour of a badge and of a key.
    property color tone: Theme.textOnSurfaceVariant

    // What is added to the width of the label, both sides together. -1 is this
    // file's own. A list of shortcuts sets it, and the font, because it works out
    // how wide its column of keys is before any of them is drawn.
    property int padding: -1
    property var labelFont: null

    signal activated

    readonly property bool badge: root.role === "badge"
    readonly property bool key: root.role === "key"

    readonly property real sidePadding: root.padding >= 0
        ? root.padding / 2
        : Fluent.controlPaddingH

    readonly property bool lit: !root.badge && (pointer.containsMouse || pointer.pressed)

    // NO ROOM ADDED FOR THE BORDER. The key gutter's model is
    // advanceWidth(label) + padding and nothing else, so the pill is exactly
    // that wide and the one-pixel border is drawn INSIDE it.
    implicitWidth: face.implicitWidth + 2 * root.sidePadding
    implicitHeight: root.key || root.badge ? Fluent.chipHeight : Fluent.controlHeight

    Rectangle {
        id: pill

        anchors.fill: parent

        radius: Fluent.controlRadius
        opacity: root.enabled ? 1 : Fluent.disabledOpacity

        // The border. A badge takes a flat stroke and never the lit one: it is
        // not a control and has no elevation to claim.
        // Dim above, bright below -- and both stops at the dim value for a
        // badge, which has no elevation to claim, and for a pill being held,
        // where Windows drops the lit border to a flat stroke.
        gradient: Gradient {
            GradientStop {
                position: 0
                color: Qt.rgba(1, 1, 1, Fluent.elevationRest)
            }
            GradientStop {
                position: 1
                color: root.badge || pointer.pressed
                    ? Qt.rgba(1, 1, 1, Fluent.elevationRest)
                    : Qt.rgba(1, 1, 1, Fluent.elevationTop)
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: 1

            radius: Fluent.controlRadius - 1
            color: {
                if (root.filled)
                    return pointer.pressed
                        ? Qt.alpha(root.accent, 0.8)
                        : root.accent;
                if (pointer.pressed)
                    return Fluent.fillPress;
                if (root.lit)
                    return Theme.surfaceContainerHigh;
                return Theme.surfaceContainerHighest;
            }

            Row {
                id: face

                anchors.centerIn: parent

                spacing: 8

                Text {
                    anchors.verticalCenter: parent.verticalCenter

                    visible: root.glyph !== ""
                    text: root.glyph
                    font.family: Theme.fontFamily
                    font.pointSize: Fluent.glyphSmallSize
                    color: root.filled ? root.accentText : Theme.textOnSurface
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter

                    visible: root.label !== ""
                    text: root.label

                    font.family: root.labelFont ? root.labelFont.family : Theme.fontFamily
                    font.pointSize: root.labelFont
                        ? root.labelFont.pointSize
                        : (root.key || root.badge ? Fluent.captionSize : Fluent.bodySize)
                    font.weight: root.labelFont ? root.labelFont.weight : Fluent.normalWeight

                    color: {
                        if (root.filled)
                            return root.accentText;
                        if (root.badge || root.key)
                            return root.tone;
                        return Theme.textOnSurface;
                    }
                }
            }
        }
    }

    // A BADGE TAKES NO INPUT AT ALL. See the header.
    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true

        enabled: !root.badge && root.enabled
        visible: !root.badge

        onClicked: root.activated()
    }
}
