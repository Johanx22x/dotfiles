pragma ComponentBehavior: Bound

import Quickshell.Widgets
import QtQuick
import qs.modules.clock
import qs.modules.media
import qs.themes.mac
import "../components"

// The latest clips of the replay buffer. Medium, the newest three in a row
// under the count; large, the newest one big and the three before it under
// it. A click plays the clip in the default player.
Widget {
    id: root

    Component.onCompleted: Replays.watch()
    Component.onDestruction: Replays.unwatch()

    readonly property bool large: root.size === "L"
    readonly property bool empty: Replays.clips.length === 0

    // Only the layout of the size shown is given clips: a hidden Image still
    // loads its picture.

    // One clip: its thumbnail, a play mark, and when it was saved. Until the
    // thumbnail exists the tile is the film of the glass with the mark on it,
    // so a clip is never a hole.
    component Clip: ClippingRectangle {
        id: tile

        property var entry: null
        property bool big: false

        radius: tile.big ? 13 : 10
        color: Mac.film2

        Image {
            anchors.fill: parent
            source: tile.entry?.thumb ?? ""
            visible: status === Image.Ready
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            sourceSize.width: Math.ceil(tile.width * 2)
            sourceSize.height: Math.ceil(tile.height * 2)
        }

        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.45; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.7) }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: tile.big ? 40 : 26
            height: width
            radius: width / 2
            color: Qt.rgba(0, 0, 0, 0.38)

            // The triangle's weight sits left of its box, so it is nudged
            // right to look centred in the circle.
            Symbol {
                anchors.centerIn: parent
                anchors.horizontalCenterOffset: 1
                name: "play"
                size: tile.big ? 20 : 13
                weight: 2.2
            }
        }

        Label {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: tile.big ? 10 : 6
            text: tile.entry ? Replays.when(tile.entry.time, Time.now) : ""
            size: tile.big ? 13 : 10
            font.weight: Font.DemiBold
            font.features: ({ tnum: 1 })
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (tile.entry)
                Replays.open(tile.entry.path)
        }
    }

    // ---------------- Nothing saved yet --------------------------------------

    Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: 6
        visible: root.empty

        Symbol { anchors.horizontalCenter: parent.horizontalCenter; name: "replay"; size: 24; color: Mac.quiet }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "No replays yet"
            size: 12
            color: Mac.quiet
        }
    }

    // ---------------- Medium ---------------------------------------------

    Item {
        anchors.fill: parent
        visible: !root.empty && !root.large

        Label { id: caption; text: "Replays"; size: 13; font.weight: Font.DemiBold; color: Mac.quiet }
        Label {
            anchors.right: parent.right
            text: Replays.count
            size: 13
            color: Mac.quiet
            font.features: ({ tnum: 1 })
        }

        Row {
            id: strip

            anchors.top: caption.bottom
            anchors.topMargin: 9
            anchors.bottom: parent.bottom
            width: parent.width
            spacing: 8

            Repeater {
                model: root.large ? [] : Replays.clips.slice(0, 3)

                Clip {
                    required property var modelData

                    entry: modelData
                    width: (strip.width - 2 * strip.spacing) / 3
                    height: strip.height
                }
            }
        }
    }

    // ---------------- Large ----------------------------------------------

    Column {
        id: stack

        anchors.fill: parent
        visible: !root.empty && root.large
        spacing: 8

        readonly property real share: (width - 2 * spacing) / 3

        Clip {
            id: newest

            width: parent.width
            height: stack.height - stack.share * 0.8 - stack.spacing
            big: true
            entry: root.large ? Replays.clips[0] ?? null : null

            // The count rides on the newest clip, where the medium size has
            // its caption.
            Rectangle {
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 8
                width: count.implicitWidth + 16
                height: 22
                radius: 11
                color: Qt.rgba(0, 0, 0, 0.38)

                Label {
                    id: count

                    anchors.centerIn: parent
                    text: Replays.count === 1 ? "1 replay" : `${Replays.count} replays`
                    size: 11
                    font.features: ({ tnum: 1 })
                }
            }
        }

        Row {
            width: stack.width
            height: stack.share * 0.8
            spacing: stack.spacing

            Repeater {
                model: root.large ? Replays.clips.slice(1, 4) : []

                Clip {
                    required property var modelData

                    entry: modelData
                    width: stack.share
                    height: parent.height
                }
            }
        }
    }
}
