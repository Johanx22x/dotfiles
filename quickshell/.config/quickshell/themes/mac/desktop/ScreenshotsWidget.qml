pragma ComponentBehavior: Bound

import Quickshell.Widgets
import QtQuick
import qs.modules.clock
import qs.modules.media
import qs.themes.mac
import "../components"

// The latest Steam screenshots. Large, the newest one across the top and the
// two before it under it; medium, the newest two side by side. The newest
// says which game it is from and how long ago it was taken. A click opens
// the full picture.
Widget {
    id: root

    Component.onCompleted: SteamScreenshots.watch()
    Component.onDestruction: SteamScreenshots.unwatch()

    readonly property bool large: root.size === "L"
    readonly property var shots: SteamScreenshots.shots
    readonly property bool empty: SteamScreenshots.known && root.shots.length === 0

    // Only the layout of the size shown is given pictures: a hidden Image
    // still loads, and the big one is a 1440p decode.

    // One screenshot. A small one draws Steam's thumbnail, which is 200 px
    // wide; the big one decodes the picture itself, at twice the size it is
    // drawn and never at its full 1440p. A thumbnail Steam has not made, or
    // lost, falls back to the picture, decoded just as small.
    component Shot: ClippingRectangle {
        id: tile

        property var entry: null
        property bool big: false
        property bool labelled: false
        property bool fallback: false

        radius: tile.big ? 13 : 10
        color: Mac.film2

        onEntryChanged: tile.fallback = false

        Image {
            anchors.fill: parent
            source: !tile.entry ? "" : SteamScreenshots.url(tile.big || tile.fallback ? tile.entry.path : tile.entry.thumb)
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: Math.ceil(tile.width * 2)
            sourceSize.height: Math.ceil(tile.height * 2)
            onStatusChanged: if (status === Image.Error && !tile.big)
                tile.fallback = true
        }

        Rectangle {
            anchors.fill: parent
            visible: tile.labelled
            gradient: Gradient {
                GradientStop { position: 0.4; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.72) }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: tile.big ? 10 : 8
            visible: tile.labelled
            spacing: 1

            Label {
                width: parent.width
                visible: text !== ""
                text: SteamScreenshots.game
                size: tile.big ? 13 : 11
                font.weight: Font.DemiBold
            }
            Label {
                width: parent.width
                text: tile.entry ? SteamScreenshots.ago(tile.entry.time, Time.now) : ""
                size: tile.big ? 11 : 10
                color: Mac.quiet
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (tile.entry)
                SteamScreenshots.open(tile.entry.path)
        }
    }

    // ---------------- Nothing taken yet ----------------------------------------

    Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: 6
        visible: root.empty

        Symbol { anchors.horizontalCenter: parent.horizontalCenter; name: "camera"; size: 24; color: Mac.quiet }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "No screenshots yet"
            size: 12
            color: Mac.quiet
        }
    }

    // ---------------- Medium ---------------------------------------------

    Row {
        id: pair

        anchors.fill: parent
        visible: !root.empty && !root.large
        spacing: 8

        Repeater {
            model: root.large ? [] : root.shots.slice(0, 2)

            Shot {
                required property var modelData
                required property int index

                entry: modelData
                labelled: index === 0
                width: (pair.width - pair.spacing) / 2
                height: pair.height
            }
        }
    }

    // ---------------- Large ----------------------------------------------

    Column {
        id: mosaic

        anchors.fill: parent
        visible: !root.empty && root.large
        spacing: 8

        Shot {
            width: parent.width
            height: (parent.height - parent.spacing) * 0.6
            big: true
            labelled: true
            entry: root.large ? root.shots[0] ?? null : null
        }

        Row {
            id: below

            width: parent.width
            height: (parent.height - parent.spacing) * 0.4
            spacing: 8

            Repeater {
                model: root.large ? root.shots.slice(1, 3) : []

                Shot {
                    required property var modelData

                    entry: modelData
                    width: (below.width - below.spacing) / 2
                    height: below.height
                }
            }
        }
    }
}
