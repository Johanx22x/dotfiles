pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.modules.wallpaper
import qs.themes.mac
import "../components"

// Slanted slices of the wallpapers, the chosen one wide in the middle, over a
// blurred copy of it.
PanelWindow {
    id: root

    required property var modelData
    readonly property int screenWidth: root.modelData?.width ?? 0
    readonly property int screenHeight: root.modelData?.height ?? 0

    // The unit of the drawing: a hundredth of the width, more when upright.
    readonly property real unit: root.screenWidth / 100 * (root.screenWidth < root.screenHeight ? 1.55 : 1)
    readonly property real stripHeight: 27 * root.unit
    readonly property real stripTop: root.screenHeight / 2 - root.stripHeight / 2 - 1.5 * root.unit

    readonly property int count: WallpaperLibrary.count

    // Where the choice is, counted without ever wrapping: the list is a ring,
    // and going past its end is one step and not a trip back. "shown" runs
    // after it, and every slice is placed from there.
    property int place: 0
    property real shown: 0
    readonly property int chosen: root.indexAt(root.place)
    readonly property var current: WallpaperLibrary.entries[root.chosen] ?? null

    // Two to a side never repeat one: a short list shows each of its own once.
    readonly property int reachRight: Math.min(5, Math.floor(root.count / 2))
    readonly property int reachLeft: Math.min(5, Math.floor((root.count - 1) / 2))

    function indexAt(place: int): int {
        return root.count > 0 ? (place % root.count + root.count) % root.count : -1;
    }

    function go(place: int): void {
        if (root.count === 0)
            return;
        root.place = place;
        glide.to = place;
        glide.restart();
    }

    function jump(index: int): void {
        glide.stop();
        root.place = Math.max(0, index);
        root.shown = root.place;
    }

    function apply(): void {
        if (root.current)
            WallpaperState.apply(root.current.path);
    }

    NumberAnimation {
        id: glide

        target: root
        property: "shown"
        duration: 500
        easing.type: Easing.Bezier
        easing.bezierCurve: Mac.easeOut
    }

    screen: modelData
    visible: WallpaperState.isOpen
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors {
        top: true
        left: true
    }
    implicitWidth: root.screenWidth
    implicitHeight: root.screenHeight

    onVisibleChanged: {
        if (!root.visible)
            return;
        root.jump(WallpaperLibrary.currentIndex);
        ground.forceActiveFocus();
        appear.restart();
    }

    // The folder changed under the open picker.
    Connections {
        target: WallpaperLibrary

        function onEntriesChanged(): void {
            if (WallpaperState.isOpen)
                root.jump(WallpaperLibrary.currentIndex);
        }
    }

    ParallelAnimation {
        id: appear

        NumberAnimation { target: ground; property: "opacity"; from: 0; to: 1; duration: 250 }
        NumberAnimation {
            target: strip
            property: "rise"
            from: 24
            to: 0
            duration: 500
            easing.type: Easing.Bezier
            easing.bezierCurve: Mac.easeOut
        }
    }

    MouseArea {
        id: ground

        property double stepped: 0

        width: root.screenWidth
        height: root.screenHeight
        acceptedButtons: Qt.AllButtons
        focus: true
        onClicked: WallpaperState.close()

        Keys.onEscapePressed: WallpaperState.close()
        Keys.onLeftPressed: root.go(root.place - 1)
        Keys.onUpPressed: root.go(root.place - 1)
        Keys.onRightPressed: root.go(root.place + 1)
        Keys.onDownPressed: root.go(root.place + 1)
        Keys.onReturnPressed: root.apply()
        Keys.onEnterPressed: root.apply()

        // A touchpad sends dozens of these for one push.
        WheelHandler {
            acceptedDevices: PointerDevice.AllDevices
            orientation: Qt.Vertical | Qt.Horizontal
            onWheel: event => {
                const turn = event.angleDelta.y || event.angleDelta.x
                    || event.pixelDelta.y || event.pixelDelta.x;
                const now = Date.now();
                if (turn === 0 || now - ground.stepped < 110)
                    return;
                ground.stepped = now;
                root.go(root.place + (turn < 0 ? 1 : -1));
            }
        }

        Backdrop {
            anchors.fill: parent
            entry: root.visible ? root.current : null
        }

        Item {
            id: strip

            property real rise: 0

            width: parent.width
            height: root.stripHeight
            y: root.stripTop + strip.rise

            // Thirteen slices, whatever the size of the library. Each keeps its
            // wallpaper while the strip moves, and takes the next one round
            // when it is out of sight at the far end.
            Repeater {
                model: root.visible ? 13 : 0

                Slice {
                    id: slice

                    required property int index
                    readonly property int first: Math.round(root.shown) - 6
                    readonly property int place: slice.first + ((slice.index - slice.first) % 13 + 13) % 13

                    distance: slice.place - root.shown
                    centre: root.screenWidth / 2
                    unit: root.unit
                    density: root.modelData?.devicePixelRatio ?? 1
                    entry: WallpaperLibrary.entries[root.indexAt(slice.place)] ?? null
                    chosen: slice.place === root.place
                    opacity: Math.max(0, Math.min(1, slice.distance > 0
                        ? root.reachRight + 1 - slice.distance : root.reachLeft + 1 + slice.distance))

                    onPicked: {
                        if (slice.chosen)
                            root.apply();
                        else
                            root.go(slice.place);
                    }
                }
            }
        }

        Rectangle {
            x: Math.round((parent.width - width) / 2)
            y: Math.round(root.stripTop + root.stripHeight + 2.4 * root.unit)
            width: Math.min(caption.implicitWidth + 34, parent.width - 28)
            height: caption.implicitHeight + 14
            radius: Math.min(20, height / 2)
            color: Qt.rgba(13 / 255, 14 / 255, 18 / 255, 0.72)

            Row {
                id: caption

                x: 17
                y: 7
                spacing: 10

                Label {
                    width: Math.min(implicitWidth, root.screenWidth - 180)
                    text: root.current?.name ?? `No wallpapers in ${WallpaperLibrary.folderLabel}`
                    font.weight: Font.DemiBold
                }

                Label {
                    visible: root.count > 0
                    text: `${root.chosen + 1} of ${root.count}`
                    font.weight: Font.DemiBold
                    opacity: 0.65
                }
            }
        }
    }
}
