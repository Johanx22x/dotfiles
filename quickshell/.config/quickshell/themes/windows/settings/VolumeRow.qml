// A row of the volume mixer: the speaker, which is the mute button, the name of
// what is sounding and where, then the number and after it the slider.
//
// The row itself is not a button and does not light up. Where there is no name the
// slider has all of the card, and where there is no room it goes under the name.

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model
import qs.themes.windows

Drawing {
    id: root

    required property Model.VolumeRow row

    readonly property bool named: root.row.label !== ""
    readonly property bool wrapped: root.named && root.width < 440
    readonly property real inset: root.nested ? 0 : Fluent.cardGapInset
    readonly property color accent: root.row.muted ? Theme.outline
        : root.row.loud ? Theme.warning : Theme.primary

    readonly property real line: Fluent.controlHeight + (words.visible ? 12 : 4)

    implicitHeight: 2 * root.inset + (root.wrapped ? root.line + slider.height + 8
        : Math.max(root.line, root.nested ? Fluent.expanderChildHeight : Fluent.cardMinHeight))

    Plate {
        anchors.fill: parent
        anchors.topMargin: root.inset
        anchors.bottomMargin: root.inset
        housed: !root.nested
        opacity: root.enabled ? 1 : Fluent.disabledOpacity

        Item {
            id: firstLine

            width: parent.width
            height: root.wrapped ? root.line : parent.height
        }

        Plate {
            id: mute

            // Its glyph stands in the column of the other cards'.
            x: Fluent.cardPadding + (Fluent.cardIconMax - width) / 2
            anchors.verticalCenter: firstLine.verticalCenter
            width: Fluent.controlHeight
            height: Fluent.controlHeight
            housed: false
            hovered: press.containsMouse
            pressed: press.pressed

            Text {
                anchors.centerIn: parent
                text: root.row.muted && root.row.mutedGlyph !== "" ? root.row.mutedGlyph : root.row.glyph
                font.family: Theme.fontFamily
                font.pointSize: Fluent.glyphSize
                color: root.row.muted ? Theme.textOnSurfaceVariant : Theme.textOnSurface
            }

            MouseArea {
                id: press

                anchors.fill: parent
                hoverEnabled: true
                onClicked: root.row.toggleMute()
            }
        }

        Column {
            id: words

            anchors.left: parent.left
            anchors.leftMargin: Fluent.cardPadding + Fluent.cardIconMax + Fluent.cardIconGap
            anchors.right: number.left
            anchors.rightMargin: Fluent.cardPadding
            anchors.verticalCenter: firstLine.verticalCenter
            visible: root.named

            Text {
                width: parent.width
                text: root.row.label
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Fluent.bodySize
                color: root.row.muted ? Theme.textOnSurfaceVariant : Theme.textOnSurface
            }

            Text {
                width: parent.width
                visible: root.row.route !== ""
                text: `${root.row.routePrefix} ${root.row.route}`
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Fluent.captionSize
                color: Theme.textOnSurfaceVariant
            }
        }

        Text {
            id: number

            // Right of the name, or next to the speaker when there is none.
            x: root.wrapped ? parent.width - width - Fluent.cardPadding
                : root.named ? slider.x - width - Fluent.controlPaddingH
                : words.anchors.leftMargin
            anchors.verticalCenter: firstLine.verticalCenter
            // The slider must not move when the number becomes a word.
            width: Math.ceil(Math.max(word.advanceWidth, most.advanceWidth))
            horizontalAlignment: Text.AlignRight
            text: root.row.muted ? word.text : `${Math.round(root.row.volume * 100)}%`
            font.family: Theme.fontFamily
            font.pointSize: Fluent.bodySize
            color: root.row.muted ? Theme.textOnSurfaceVariant
                : root.row.loud ? Theme.warning : Theme.textOnSurface

            TextMetrics {
                id: word

                font: number.font
                text: "muted"
            }

            TextMetrics {
                id: most

                font: number.font
                text: "150%"
            }
        }

        VolumeSlider {
            id: slider

            readonly property real start: root.wrapped ? words.anchors.leftMargin
                : root.named ? parent.width - Fluent.cardPadding - Math.max(Fluent.cardContentMinWidth, parent.width * 0.34)
                : number.x + number.width + Fluent.controlPaddingH

            x: start
            y: root.wrapped ? root.line - 4 : (parent.height - height) / 2
            width: parent.width - start - Fluent.cardPadding

            // The page scrolls under the pointer; that is not turning it down.
            wheelEnabled: false
            value: root.row.volume
            maximum: root.row.maximum
            notch: 1
            accent: root.accent
            onMoved: value => root.row.setVolume(value)
        }

        LevelMeter {
            anchors.left: slider.left
            anchors.right: slider.right
            anchors.top: slider.bottom
            anchors.topMargin: -4
            visible: root.row.showMeter
            peak: root.row.peak
            active: root.row.showMeter && !root.row.muted
            accent: root.accent
        }
    }
}
