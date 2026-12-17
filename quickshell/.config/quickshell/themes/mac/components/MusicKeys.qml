import QtQuick
import qs
import qs.themes.mac

Row {
    id: root

    property int side: 32

    spacing: 4

    RoundButton {
        width: root.side
        height: root.side
        symbol: "previous"
        enabled: Track.canPrevious
        onClicked: Track.previous()
    }

    RoundButton {
        width: root.side
        height: root.side
        symbol: Track.playing ? "pause" : "play"
        symbolColor: "#111111"
        fill: Mac.ink
        hoverFill: Qt.rgba(1, 1, 1, 0.85)
        enabled: Track.canToggle
        onClicked: Track.toggle()
    }

    RoundButton {
        width: root.side
        height: root.side
        symbol: "next"
        enabled: Track.canNext
        onClicked: Track.next()
    }
}
