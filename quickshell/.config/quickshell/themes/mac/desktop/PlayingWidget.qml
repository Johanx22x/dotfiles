pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs.modules.clock
import qs.modules.games
import qs.themes.mac
import "../components"

// The games played last, as their art: four in the large size, two in the
// medium one, newest first, each with when it was played and for how long.
// A click starts it again through the launcher it came from.
Widget {
    id: root

    Component.onCompleted: RecentGames.watch()
    Component.onDestruction: RecentGames.unwatch()

    readonly property bool large: root.size === "L"
    readonly property int count: root.large ? 4 : 2
    readonly property real gap: 8

    margin: 12

    // "Today", "Yesterday", "3 days ago", then the date. Counted in calendar
    // days and not in hours, so last night is yesterday even at nine in the
    // morning. Time.now ticks by the minute, so Today becomes Yesterday at
    // midnight without anything being read again.
    function when(at: real, now: date): string {
        const day = moment => new Date(moment.getFullYear(), moment.getMonth(), moment.getDate()).getTime();
        const played = new Date(at);
        const days = Math.round((day(now) - day(played)) / 86400000);
        if (days <= 0)
            return "Today";
        if (days === 1)
            return "Yesterday";
        if (days < 7)
            return `${days} days ago`;
        return Qt.formatDate(played, played.getFullYear() === now.getFullYear() ? "MMM d" : "MMM yyyy");
    }

    function played(minutes: real): string {
        if (minutes < 1)
            return "";
        return minutes < 60 ? `${Math.round(minutes)} min` : `${Math.round(minutes / 60)} h`;
    }

    Label {
        id: caption

        width: parent.width
        text: "Continue playing"
        size: 13
        font.weight: Font.DemiBold
        color: Mac.quiet
    }

    Grid {
        id: tiles

        anchors.top: caption.bottom
        anchors.topMargin: root.large ? 8 : 6
        anchors.bottom: parent.bottom
        width: parent.width
        visible: RecentGames.games.length > 0
        columns: 2
        spacing: root.gap

        readonly property real side: (width - root.gap) / 2
        readonly property real tall: root.large ? (height - root.gap) / 2 : height

        // A slot with no game is drawn as an empty tile, so two games in the
        // large size are a half-full shelf and not a hole.
        Repeater {
            model: root.count

            Item {
                id: tile

                required property int index
                readonly property var game: RecentGames.games[tile.index] ?? null

                width: tiles.side
                height: tiles.tall
                scale: pointer.pressed ? 0.97 : 1

                Behavior on scale { NumberAnimation { duration: 120 } }

                ClippingRectangle {
                    anchors.fill: parent
                    radius: 10
                    color: tile.game ? Mac.film2 : Mac.film

                    Symbol {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -8
                        visible: tile.game !== null && picture.status !== Image.Ready
                        name: "gamepad"
                        size: 28
                        color: Mac.quiet
                    }

                    Image {
                        id: picture

                        anchors.fill: parent
                        source: tile.game?.art ?? ""
                        // Decoded for the tile, twice over for a scaled
                        // monitor, in steps of 64 like Cover: Steam's hero art
                        // is 1920 pixels wide and would otherwise be decoded
                        // whole. Both sides, so the wide art is decoded tall
                        // enough to be cropped and not stretched.
                        readonly property int side: Math.max(128, Math.ceil(Math.max(tile.width, tile.height) * 2 / 64) * 64)
                        sourceSize.width: picture.side
                        sourceSize.height: picture.side
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        smooth: true
                        mipmap: true
                    }

                    // The names are white on whatever the art is, so the
                    // bottom of every tile is darkened, from a little above
                    // the name down, enough to read them on a white cover.
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: Math.min(parent.height, words.height + 30)
                        visible: tile.game !== null
                        gradient: Gradient {
                            GradientStop { position: 0; color: "transparent" }
                            GradientStop { position: 0.45; color: Qt.rgba(0, 0, 0, 0.6) }
                            GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.86) }
                        }
                    }

                    Rectangle {
                        anchors.fill: parent
                        visible: pointer.containsMouse
                        color: Mac.film
                    }
                }

                Column {
                    id: words

                    x: 8
                    width: parent.width - 16
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 7
                    visible: tile.game !== null

                    Label {
                        width: parent.width
                        text: tile.game?.name ?? ""
                        // Two lines where the tile is tall enough: most
                        // names are longer than a tile is wide.
                        wrapMode: Text.WordWrap
                        maximumLineCount: root.large ? 2 : 1
                        lineHeight: 0.92
                        size: 11.5
                        font.weight: Font.DemiBold
                    }
                    Label {
                        width: parent.width
                        text: tile.game ? [root.when(tile.game.lastPlayed, Time.now), root.played(tile.game.minutes)].filter(part => part !== "").join(" · ") : ""
                        size: 10
                        color: Mac.faint
                        font.features: ({ tnum: 1 })
                    }
                }

                MouseArea {
                    id: pointer

                    anchors.fill: parent
                    enabled: tile.game !== null
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: RecentGames.launch(tile.game.key)
                }
            }
        }
    }

    // Nothing played yet, or no launcher on this machine: said, not left as
    // an empty box. Before the first read nothing is said, so a desktop that
    // has games does not flash "none" for a moment as it comes up.
    Item {
        anchors.top: caption.bottom
        anchors.bottom: parent.bottom
        width: parent.width
        visible: RecentGames.known && RecentGames.games.length === 0

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            spacing: 4

            Symbol {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.large
                name: "gamepad"
                size: 30
                color: Mac.quiet
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: "Nothing played yet"
                size: 13
                font.weight: Font.DemiBold
            }
            Label {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                maximumLineCount: 2
                text: "Games you play show up here"
                size: 11
                color: Mac.quiet
            }
        }
    }
}
