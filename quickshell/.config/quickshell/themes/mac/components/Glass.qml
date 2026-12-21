import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Widgets
import qs
import qs.modules
import qs.themes.mac

// A pane: the frosted wallpaper behind it, a tint of the scheme and a hairline.
// It has to be told where on the monitor it is, because a Wayland surface is
// never told: screenX and screenY are the pane's own corner.
Item {
    id: root

    required property var screen
    property real screenX: 0
    property real screenY: 0
    property real radius: 20
    property color tint: Theme.surfaceContainer
    property real density: 0.66
    property bool frosted: Mac.frosted
    property bool border: true
    property bool shadow: true

    // ---------------- Live glass ----------------------------------------------
    // Under niri the blur is the compositor's (Mac.liveGlass): the pane names
    // its shape through BlurRegions, and its window hands the union to niri.
    //
    // A PIXEL INSIDE, AND A RIM OF FROST UNDER THE EDGE. A Wayland region is
    // whole-pixel rectangles with no coverage, so a region flush with the
    // rounded corner either blurs a staircase of pixels outside the curve or
    // leaves one inside it unblurred. Standing it a pixel in keeps the blur
    // inside the shape, and the thin band it leaves -- the one that was a dark
    // ring in August, see the spike branch -- is painted with the still frost
    // and covered by the hairline. A still frame two pixels wide does not show
    // that it is still.
    readonly property bool live: Mac.liveGlass && root.frosted && root.visible
        && root.width > 4 && root.height > 4
    readonly property int rim: 2
    readonly property QtObject window: QsWindow.window
    property QtObject registered: null

    function sync(): void {
        const wanted = root.live ? root.window : null;
        if (wanted === root.registered)
            return;
        if (root.registered)
            BlurRegions.remove(hole);
        if (wanted)
            BlurRegions.add(wanted, hole);
        root.registered = wanted;
    }

    onLiveChanged: root.sync()
    onWindowChanged: root.sync()
    Component.onCompleted: root.sync()
    Component.onDestruction: BlurRegions.remove(hole)

    Item {
        id: inside

        anchors.fill: parent
        anchors.margins: 1
    }

    Region {
        id: hole

        item: inside
        radius: Math.max(0, Math.round(root.radius) - 1)
    }

    // A Region re-reads its item when the ITEM moves or resizes, and never when
    // something above it does. A popout is centred in a window that grows and
    // scales in as it opens, so its blur stayed where the pane had been and
    // the rest of the pane showed the desktop through, sharp.
    TransformWatcher {
        a: root.live ? root.QsWindow.contentItem : null
        b: inside
        onTransformChanged: hole.changed()
    }

    RectangularShadow {
        anchors.fill: parent
        visible: root.shadow
        radius: root.radius
        blur: 30
        offset.y: 8
        color: Qt.rgba(0, 0, 0, 0.36)
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: root.radius
        // Live, what is behind is the compositor's blur and must show through.
        color: root.live ? "transparent" : root.tint

        Item {
            id: frosting

            anchors.fill: parent
            // Live, drawn only through the rim mask below.
            visible: !root.live
            layer.enabled: root.live

            Loader {
                active: root.frosted && root.visible
                x: -root.screenX
                y: -root.screenY
                width: root.screen?.width ?? 0
                height: root.screen?.height ?? 0
                sourceComponent: Frost {}
                // Each monitor's own wallpaper behind its glass.
                onLoaded: (item as Frost).screenName = Qt.binding(() => root.screen?.name ?? "")
            }
        }

        // Live, only the rim: the band under the edge the region leaves.
        MultiEffect {
            anchors.fill: parent
            visible: root.live
            source: frosting
            maskEnabled: true
            maskSource: rimShape
            maskSpreadAtMin: 1
            maskThresholdMin: 0
        }

        Rectangle {
            id: rimShape

            anchors.fill: parent
            radius: root.radius
            color: "transparent"
            border.width: root.rim
            border.color: "white"
            visible: false
            layer.enabled: root.live
        }

        Rectangle {
            anchors.fill: parent
            visible: root.frosted
            color: Qt.alpha(root.tint, Mac.glassAlpha(root.density))
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: root.radius
        color: "transparent"
        border.width: root.border ? 1 : 0
        border.color: Mac.edge
    }
}
