import QtQuick
import qs
import qs.themes.mac
import "../components"

// What is playing. With nothing on, it says so instead of leaving a hole.
Widget {
    id: root

    readonly property bool on: Track.active !== null && Track.title !== ""
    readonly property bool small: root.size === "S"
    readonly property bool timed: root.on && (Track.active?.lengthSupported ?? false) && (Track.active?.length ?? 0) > 0

    margin: root.small ? 0 : 14

    Cover {
        id: cover

        width: root.small ? parent.width : parent.height
        height: parent.height
        radius: root.small ? 22 : 13

        Rectangle {
            anchors.fill: parent
            visible: root.small
            gradient: Gradient {
                GradientStop { position: 0.3; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.82) }
            }
        }
    }

    Column {
        visible: root.small
        x: 12
        width: parent.width - 24
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 10
        spacing: 4

        Label { width: parent.width; text: root.on ? Track.title : "Not playing"; size: 13; font.weight: Font.DemiBold }
        MusicKeys { visible: root.on; side: 28 }
    }

    Item {
        visible: !root.small
        anchors.left: cover.right
        anchors.leftMargin: 14
        anchors.right: parent.right
        height: parent.height

        Label { id: title; width: parent.width; text: root.on ? Track.title : "Not playing"; size: 15; font.weight: Font.DemiBold }
        // Who is playing it too, so it is clear which player the keys drive.
        Label {
            anchors.top: title.bottom
            width: parent.width
            text: !root.on ? "" : [Track.performer, Track.app].filter(part => part !== "").join(" · ")
            size: 13
            color: Mac.quiet
        }
        SongLine {
            id: line

            anchors.bottom: times.top
            anchors.bottomMargin: 3
            width: parent.width
            visible: root.timed
        }
        Item {
            id: times

            anchors.bottom: keys.top
            anchors.bottomMargin: 5
            width: parent.width
            height: gone.implicitHeight
            visible: root.timed

            Label { id: gone; text: Mac.clock(line.at); size: 11; color: Mac.quiet; font.features: ({ tnum: 1 }) }
            Label {
                anchors.right: parent.right
                text: `−${Mac.clock(line.length - line.at)}`
                size: 11
                color: Mac.quiet
                font.features: ({ tnum: 1 })
            }
        }
        MusicKeys { id: keys; visible: root.on; anchors.bottom: parent.bottom; side: 30 }
    }
}
