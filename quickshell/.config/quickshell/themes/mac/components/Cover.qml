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
        sourceSize.width: 720
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        smooth: true
        mipmap: true
    }
}
