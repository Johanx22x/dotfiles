import QtQuick
import qs
import qs.themes.mac

// How far into the song it is, and the place to move it. MPRIS does not
// announce the position, so it is asked for while this is on screen and
// something plays.
//
// IT CAN BE DRAGGED, AND IT SEEKS ONCE. While the knob is held the line follows
// the pointer and the player is left alone; the position is sent when the
// knob is let go. A seek on every move would send a player dozens of them a
// second, and a browser answers each by buffering.
Item {
    id: root

    readonly property var player: Track.active
    readonly property bool seekable: root.player?.canSeek ?? false
    readonly property real length: root.player && root.player.lengthSupported ? root.player.length : 0

    // The seconds shown: where the knob is while it is held, or where the
    // song is.
    readonly property real at: pointer.pressed ? pointer.held * root.length : (root.player?.position ?? 0)
    readonly property real fraction: root.length > 0 ? Math.max(0, Math.min(1, root.at / root.length)) : 0

    implicitHeight: 5

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Mac.film3
    }

    Rectangle {
        width: parent.width * root.fraction
        height: parent.height
        radius: height / 2
        color: Mac.ink
    }

    // Only on a player that can seek, so a knob is never offered for nothing.
    Rectangle {
        x: parent.width * root.fraction - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: 13
        height: 13
        radius: width / 2
        color: Mac.ink
        visible: root.seekable && (pointer.containsMouse || pointer.pressed)
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.visible && Track.playing
        onTriggered: root.player?.positionChanged()
    }

    MouseArea {
        id: pointer

        // Where the knob is held, from 0 to 1.
        property real held: 0

        function place(x: real): void {
            pointer.held = Math.max(0, Math.min(1, (x - 8) / root.width));
        }

        anchors.fill: parent
        anchors.margins: -8
        enabled: root.seekable && root.length > 0
        hoverEnabled: true
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        preventStealing: true
        onPressed: mouse => pointer.place(mouse.x)
        onPositionChanged: mouse => {
            if (pointer.pressed)
                pointer.place(mouse.x);
        }
        onReleased: {
            if (!root.player)
                return;
            root.player.position = pointer.held * root.length;
            // Read back at once, or the knob jumps back to where the song was
            // until the next tick asks.
            root.player.positionChanged();
        }
    }
}
