pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import qs
import qs.themes.mac
import "../components"

// One wallpaper as a rounded card or a hexagon, for the layouts that show many
// at once. Slice.qml is the parallelogram of the strip; this is the same
// picture with a different cut, and the same rules about what is read when.
Item {
    id: root

    property var entry: null
    property bool chosen: false
    property real density: 1
    // "rect" or "hex". A hexagon here has its flat sides up and down.
    property string shape: "rect"
    property real radius: 10
    // A download's share done, 0 to 1, or -1 when nothing is downloading.
    property real progress: -1
    // "done": a Workshop result already in the collection. "workshop": one of
    // the collection that came from there.
    property string marker: ""
    // How far the tile is from the chosen one, 0 for it; the far ones fade.
    property real dim: 0
    // Whether the ones not chosen are darkened at all.
    property bool shaded: true
    // The size the pictures are decoded at, in pixels. NOT bound to the tile's
    // own width: the chosen one grows, and an Image whose sourceSize moves on
    // every frame of that animation decodes its file again on every frame and
    // is blank while it does. The board hands in the largest the tile gets.
    property size textureSize: Qt.size(root.width * root.density, root.height * root.density)
    signal picked

    // The thumbnail may not have been made yet, and then the picture does.
    property bool thumbFailed: false
    onEntryChanged: root.thumbFailed = false

    Connections {
        target: Config

        function onWallpaperThumbsRevisionChanged(): void {
            root.thumbFailed = false;
        }
    }

    // Nothing heavy is read while the selection runs past.
    property bool settled: false
    onChosenChanged: {
        root.settled = false;
        if (root.chosen)
            settle.restart();
        else
            settle.stop();
    }
    Component.onCompleted: if (root.chosen)
        settle.restart()

    Timer {
        id: settle

        interval: 250
        onTriggered: root.settled = true
    }

    // Drawn only as the texture the cut below is filled with. Being hidden,
    // nothing in it may show or hide itself by `visible` (Slice.qml says why):
    // everything in here that comes and goes uses opacity.
    Item {
        id: picture

        anchors.fill: parent
        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            color: Theme.surfaceContainer
        }

        Image {
            id: thumb

            anchors.fill: parent
            source: root.entry ? (root.thumbFailed ? root.entry.fullUrl : root.entry.thumbUrl) : ""
            sourceSize: root.thumbFailed ? root.textureSize : undefined
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            onStatusChanged: if (thumb.status === Image.Error && !root.thumbFailed
                    && (root.entry?.fullUrl ?? "") !== "")
                root.thumbFailed = true
        }

        Image {
            anchors.fill: parent
            source: root.settled ? (root.entry?.fullUrl ?? "") : ""
            sourceSize: root.textureSize
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0

            Behavior on opacity { NumberAnimation { duration: 150 } }
        }

        Loader {
            anchors.fill: parent
            active: root.settled && (root.entry?.previewUrl ?? "") !== ""
            sourceComponent: MovingPreview {
                folder: root.entry?.previewUrl ?? ""
            }
        }

        // A Workshop result has only the preview Steam serves, often a GIF.
        Loader {
            anchors.fill: parent
            active: root.settled && (root.entry?.fullUrl ?? "").startsWith("https://")
            sourceComponent: AnimatedImage {
                source: root.entry?.fullUrl ?? ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: status === Image.Ready ? 1 : 0
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: root.chosen || !root.shaded ? 0 : Math.min(0.55, 0.18 + 0.09 * root.dim)

            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        // The download, filling the tile from the bottom.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: parent.height * Math.max(0, Math.min(1, root.progress))
            opacity: root.progress >= 0 ? 1 : 0
            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.3)

            Behavior on height { NumberAnimation { duration: 400 } }

            Rectangle {
                width: parent.width
                height: 2
                color: Theme.primary
            }
        }
    }

    // The cut: a rounded rectangle or a hexagon, as a mask.
    Item {
        id: cut

        anchors.fill: parent
        visible: false
        layer.enabled: true
        layer.smooth: true

        // By opacity and not `visible`, for the reason given on `picture`: a
        // board that changes layout keeps its tiles and changes their cut.
        Rectangle {
            anchors.fill: parent
            opacity: root.shape !== "hex" ? 1 : 0
            radius: root.radius
            color: "#ffffff"
        }

        HexShape {
            anchors.fill: parent
            opacity: root.shape === "hex" ? 1 : 0
            color: "#ffffff"
        }
    }

    MultiEffect {
        anchors.fill: parent
        source: picture
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: cut
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    // Marks, over the cut and inside it.
    Rectangle {
        visible: root.marker === "done"
        x: root.width * (root.shape === "hex" ? 0.68 : 1) - width - 8
        y: 8
        width: 10
        height: 10
        radius: 5
        color: Mac.green
    }

    Rectangle {
        visible: root.marker === "workshop" && root.chosen
        x: (root.width - width) / 2
        y: root.shape === "hex" ? 10 : 8
        width: badge.implicitWidth + 14
        height: badge.implicitHeight + 6
        radius: 7
        color: Qt.rgba(0, 0, 0, 0.55)

        Label {
            id: badge

            anchors.centerIn: parent
            text: "Workshop"
            size: 11
            font.weight: Font.DemiBold
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()

        // Neighbouring hexagons' boxes overlap at their slanted sides.
        containmentMask: QtObject {
            function contains(point: point): bool {
                if (root.shape !== "hex")
                    return point.x >= 0 && point.y >= 0 && point.x <= root.width && point.y <= root.height;
                const dy = Math.abs(point.y - root.height / 2) / (root.height / 2);
                const inset = root.width * 0.25 * dy;
                return dy <= 1 && point.x >= inset && point.x <= root.width - inset;
            }
        }
    }
}
