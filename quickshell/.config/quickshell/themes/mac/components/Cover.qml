import QtQuick
import Quickshell.Widgets
import qs

// The cover of what is playing. A song without one gets a note on the accent.
ClippingRectangle {
    id: root

    readonly property string url: Track.active ? Track.coverFor(Track.active) : ""

    color: Theme.primaryContainer

    Symbol {
        anchors.centerIn: parent
        visible: picture.status !== Image.Ready
        name: "note"
        size: Math.min(root.width, root.height) * 0.5
        color: Theme.textOnPrimaryContainer
    }

    Image {
        id: picture

        anchors.fill: parent
        source: root.url
        // Decoded at the size it is drawn, twice over for a scaled monitor,
        // and no larger: it was 720 for every cover, most of them 52 or 100
        // pixels. Both sides, so a wide picture is decoded tall enough to be
        // cropped and not stretched. In steps of 64, so a resize that
        // animates does not decode the picture again on every frame.
        readonly property int side: Math.max(128, Math.ceil(Math.max(root.width, root.height) * 2 / 64) * 64)
        sourceSize.width: picture.side
        sourceSize.height: picture.side
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
    }
}
