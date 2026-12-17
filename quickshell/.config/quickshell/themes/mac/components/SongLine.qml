import QtQuick
import qs
import qs.themes.mac

// How far into the song it is. MPRIS does not announce the position, so it is
// asked for while this is on screen and something plays.
Rectangle {
    id: root

    readonly property var player: Track.active
    readonly property real fraction: root.player && root.player.lengthSupported && root.player.length > 0
        ? Math.max(0, Math.min(1, root.player.position / root.player.length)) : 0

    implicitHeight: 5
    radius: height / 2
    color: Mac.film3

    Rectangle {
        width: parent.width * root.fraction
        height: parent.height
        radius: parent.radius
        color: Mac.ink
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && Track.playing
        onTriggered: root.player?.positionChanged()
    }

    MouseArea {
        anchors.fill: parent
        anchors.margins: -8
        enabled: root.player?.canSeek ?? false
        onClicked: mouse => root.player.position = root.player.length
            * Math.max(0, Math.min(1, (mouse.x - 8) / root.width))
    }
}
