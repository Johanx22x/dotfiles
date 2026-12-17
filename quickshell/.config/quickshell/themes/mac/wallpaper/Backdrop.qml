pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Effects

// The chosen wallpaper, blurred and dark -- or nearly as it is, when `sharp` --
// behind everything. Two of them, so
// that one fades in over the other.
//
// Blurred at a sixth of the size and stretched, like the glass: there is no
// detail left to lose.
Rectangle {
    id: root

    property var entry: null
    property int front: 0
    // The wallpaper as it is, barely softened and barely darkened, for a layout
    // whose seams are meant to show it.
    property bool sharp: false

    color: "#08090d"
    clip: true

    onEntryChanged: {
        if (root.entry) {
            root.load();
            return;
        }
        fade.stop();
        for (let i = 0; i < layers.count; i++) {
            layers.itemAt(i).opacity = 0;
            layers.itemAt(i).entry = null;
        }
    }

    // The one below is still seen while the other comes in over it, so it is
    // left alone until that is over.
    function load(): void {
        const back = layers.itemAt(1 - root.front);
        if (!back || !root.entry || fade.running || layers.itemAt(root.front).entry === root.entry)
            return;
        back.entry = root.entry;
        root.swap();
    }

    function swap(): void {
        const back = layers.itemAt(1 - root.front);
        if (!back?.ready || fade.running)
            return;
        root.front = 1 - root.front;
        fade.target = back;
        fade.start();
    }

    NumberAnimation {
        id: fade

        property: "opacity"
        from: 0
        to: 1
        duration: 500
        onFinished: root.load()
    }

    Repeater {
        id: layers

        model: 2

        Item {
            id: sheet

            required property int index
            property var entry: null
            property bool thumbFailed: false
            readonly property bool ready: picture.status === Image.Ready
            readonly property int division: root.sharp ? 2 : 6

            anchors.fill: parent
            z: root.front === sheet.index ? 1 : 0
            opacity: 0
            onEntryChanged: sheet.thumbFailed = false
            onReadyChanged: root.swap()

            Image {
                id: picture

                width: Math.ceil(root.width / sheet.division)
                height: Math.ceil(root.height / sheet.division)
                source: sheet.entry ? (sheet.thumbFailed ? sheet.entry.fullUrl : sheet.entry.thumbUrl) : ""
                sourceSize.width: 480
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                visible: false
                layer.enabled: true
                onStatusChanged: if (picture.status === Image.Error && !sheet.thumbFailed)
                    sheet.thumbFailed = true
            }

            MultiEffect {
                width: picture.width
                height: picture.height
                scale: sheet.division
                transformOrigin: Item.TopLeft
                source: picture
                autoPaddingEnabled: false
                blurEnabled: true
                blurMax: 16
                blur: root.sharp ? 0.1 : 0.8
                layer.enabled: true
                layer.smooth: true
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        z: 2
        color: "#000000"
        opacity: root.sharp ? 0.15 : 0.5
    }
}
