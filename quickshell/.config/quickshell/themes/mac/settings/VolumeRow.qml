// The volume of a device or of an application. Its picture is the mute button, so it is
// drawn here where other rows leave theirs out.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.VolumeRow row

    readonly property color accent: root.row.muted ? Mac.film3 : root.row.loud ? Mac.amber : Theme.primary

    implicitHeight: Math.max(52, words.implicitHeight + 20)

    Rectangle {
        id: mute

        x: root.lead - 5
        anchors.verticalCenter: parent.verticalCenter
        width: 30
        height: 30
        radius: 15
        color: press.containsMouse ? Mac.film2 : "transparent"

        Glyph {
            anchors.centerIn: parent
            text: root.row.muted && root.row.mutedGlyph !== "" ? root.row.mutedGlyph : root.row.glyph
            size: 17
            color: root.row.muted ? Mac.dim : Mac.ink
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

        x: mute.x + mute.width + 8
        width: slider.x - x - 16
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Label {
            width: parent.width
            text: root.row.label
        }

        Label {
            width: parent.width
            visible: root.row.route !== ""
            text: `${root.row.routePrefix} ${root.row.route}`
            size: 12.5
            font.weight: Font.Normal
            color: Mac.dim
        }
    }

    Slide {
        id: slider

        x: number.x - width - 10
        anchors.verticalCenter: parent.verticalCenter
        width: root.width * 0.42
        value: root.row.volume
        maximum: root.row.maximum
        notch: 1
        accent: root.accent
        onMoved: value => root.row.setVolume(value)
    }

    // What is sounding now, under the slider it belongs to.
    Rectangle {
        x: slider.x
        anchors.top: slider.bottom
        anchors.topMargin: 2
        width: slider.width
        height: 3
        radius: 1.5
        visible: root.row.showMeter
        color: Mac.film

        Rectangle {
            readonly property real level: root.row.showMeter && !root.row.muted
                ? Volume.loudness(root.row.peak) : 0

            width: parent.width * level
            height: parent.height
            radius: parent.radius
            color: level > 0.95 ? Mac.red : Mac.green
        }
    }

    Label {
        id: number

        x: root.width - width - root.pad
        width: Math.ceil(Math.max(widest.advanceWidth, silent.advanceWidth))
        height: parent.height
        horizontalAlignment: Text.AlignRight
        text: root.row.muted ? silent.text : `${Math.round(root.row.volume * 100)}%`
        size: 13
        color: root.row.loud && !root.row.muted ? Mac.amber : Mac.dim

        TextMetrics {
            id: widest
            font: number.font
            text: "150%"
        }

        TextMetrics {
            id: silent
            font: number.font
            text: "Muted"
        }
    }
}
