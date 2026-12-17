pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import qs

// One wallpaper cut to a parallelogram. Its place and width follow from how far
// it is from the middle, which may be a fraction while the strip moves.
Item {
    id: root

    property real distance: 0
    property real centre: 0
    property real unit: 1
    property real density: 1
    property var entry: null
    property bool chosen: false
    signal picked

    readonly property real away: Math.abs(root.distance)
    readonly property real near: Math.min(1, root.away)
    readonly property real beyond: Math.max(0, root.away - 1)
    readonly property real slant: 4.4 * root.unit

    x: root.centre + root.unit * (root.distance > 0
        ? -22 + 40.1 * root.near + 8.5 * root.beyond
        : -22 - 8.5 * root.near - 8.5 * root.beyond)
    width: root.unit * (44 - 31.6 * root.near)
    height: 27 * root.unit
    z: 20 - root.away
    visible: root.opacity > 0

    // The thumbnail may not have been made yet, and then the picture does.
    property bool thumbFailed: false
    onEntryChanged: root.thumbFailed = false

    Connections {
        target: Config

        function onWallpaperThumbsRevisionChanged(): void {
            root.thumbFailed = false;
        }
    }

    // Nothing heavy is read while the strip runs past.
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

    // The textures have two sizes and not one for each frame of the movement:
    // only the slice in the middle and the one coming to it need the wide one.
    Item {
        id: picture

        width: Math.ceil((root.near < 1 ? 44 : 12.4) * root.unit)
        height: root.height
        x: (root.width - width) / 2
        visible: false
        layer.enabled: true

        Item {
            x: (parent.width - width) / 2
            width: Math.ceil(44 * root.unit)
            height: parent.height

            Rectangle {
                anchors.fill: parent
                color: Theme.surfaceContainer
            }

            Image {
                id: thumb

                anchors.fill: parent
                source: root.entry ? (root.thumbFailed ? root.entry.fullUrl : root.entry.thumbUrl) : ""
                sourceSize: root.thumbFailed ? full.sourceSize : undefined
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                onStatusChanged: if (thumb.status === Image.Error && !root.thumbFailed
                        && (root.entry?.fullUrl ?? "") !== "")
                    root.thumbFailed = true
            }

            Image {
                id: full

                anchors.fill: parent
                source: root.settled ? (root.entry?.fullUrl ?? "") : ""
                sourceSize: Qt.size(width * root.density, height * root.density)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                opacity: full.status === Image.Ready ? 1 : 0

                Behavior on opacity { NumberAnimation { duration: 150 } }
            }

            Loader {
                anchors.fill: parent
                active: root.settled && (root.entry?.previewUrl ?? "") !== ""
                sourceComponent: MovingPreview {
                    folder: root.entry?.previewUrl ?? ""
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            color: "#000000"
            opacity: 0.4 * root.near
        }
    }

    Shape {
        id: cut

        readonly property real from: (width - root.width) / 2
        readonly property real to: cut.from + root.width

        x: picture.x
        width: picture.width
        height: picture.height
        visible: false
        layer.enabled: true
        layer.smooth: true
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: "#ffffff"
            startX: cut.from + root.slant
            startY: 0

            PathLine { x: cut.to; y: 0 }
            PathLine { x: cut.to - root.slant; y: cut.height }
            PathLine { x: cut.from; y: cut.height }
            PathLine { x: cut.from + root.slant; y: 0 }
        }
    }

    MultiEffect {
        x: picture.x
        width: picture.width
        height: picture.height
        source: picture
        autoPaddingEnabled: false
        maskEnabled: true
        maskSource: cut
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.picked()

        // The boxes of two neighbours overlap where their slants meet.
        containmentMask: QtObject {
            function contains(point: point): bool {
                const lean = root.slant * (1 - point.y / root.height);
                return point.y >= 0 && point.y <= root.height
                    && point.x >= lean && point.x <= root.width - root.slant + lean;
            }
        }
    }
}
