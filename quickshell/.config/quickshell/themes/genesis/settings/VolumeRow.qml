// The volume of a device or of one application.
//
// A device is drawn at full size with its level under the slider; an application
// gets its name and where it is playing above a smaller one.

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model

Item {
    id: root

    required property Model.VolumeRow row

    readonly property bool stream: root.row.stream
    readonly property bool muted: root.row.muted
    readonly property color accent: root.muted ? Theme.outline
        : root.row.loud ? Theme.warning : Theme.primary

    implicitHeight: root.stream ? 52 : 46
    opacity: root.enabled ? 1 : 0.4

    Rectangle {
        id: mute

        x: Theme.groupPadding - 6
        y: root.stream ? 3 : (root.height - height) / 2
        width: root.stream ? 30 : 32
        height: width
        radius: height / 2
        color: press.containsMouse ? Theme.surfaceContainerHighest : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }

        Text {
            anchors.centerIn: parent
            text: root.muted && root.row.mutedGlyph !== "" ? root.row.mutedGlyph : root.row.glyph
            font.family: Theme.fontFamily
            font.pointSize: root.stream ? Theme.iconSize - 1 : Theme.iconSize + 2
            color: root.muted ? Theme.outline
                : root.stream ? Theme.textOnSurfaceVariant : Theme.textOnSurface
        }

        MouseArea {
            id: press

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.row.toggleMute()
        }
    }

    Text {
        id: percent

        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: mute.verticalCenter
        // As wide as the widest thing it says, so the slider does not move.
        width: Math.max(mutedWord.advanceWidth, loudest.advanceWidth)
        horizontalAlignment: Text.AlignRight
        text: root.muted ? mutedWord.text : `${Math.round(root.row.volume * 100)}%`
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize - 1
        color: root.muted ? Theme.outline : root.row.loud ? Theme.warning : Theme.textOnSurface

        TextMetrics {
            id: mutedWord
            font: percent.font
            text: "muted"
        }

        TextMetrics {
            id: loudest
            font: percent.font
            text: "150%"
        }
    }

    Text {
        anchors.left: mute.right
        anchors.leftMargin: Theme.itemSpacing
        anchors.right: percent.left
        anchors.rightMargin: Theme.itemSpacing
        anchors.verticalCenter: mute.verticalCenter
        visible: root.stream
        text: root.row.route === "" ? root.row.label
            : `${root.row.label} · ${root.row.routePrefix} ${root.row.route}`
        elide: Text.ElideRight
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize
        font.weight: Theme.fontWeight
        color: root.muted ? Theme.outline : Theme.textOnSurface
    }

    VolumeSlider {
        id: slider

        anchors.left: mute.right
        anchors.leftMargin: Theme.itemSpacing
        anchors.right: root.stream ? percent.right : percent.left
        anchors.rightMargin: root.stream ? 0 : Theme.itemSpacing
        y: root.stream ? mute.y + mute.height - 2 : (root.height - height) / 2

        // The page scrolls; a wheel over it is not a volume change.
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
        visible: root.row.showMeter
        peak: root.row.peak
        active: root.row.showMeter && !root.muted
        accent: root.accent
    }
}
