import QtQuick
import qs

// The frames the core took out of a live wallpaper, one after another.
Image {
    id: root

    required property string folder
    property int frame: 1

    // How many there are is not written anywhere: the first one missing says.
    property int last: 0

    source: Config.wallpaperPreviewFrameUrl(root.folder, root.frame)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
    cache: false
    retainWhileLoading: true

    onStatusChanged: {
        if (root.status !== Image.Error || root.frame === 1)
            return;
        root.last = root.frame - 1;
        root.frame = 1;
    }

    Timer {
        interval: 1000 / Config.wallpaperPreviewFps
        running: root.status === Image.Ready && root.last !== 1
        repeat: true
        onTriggered: root.frame = root.frame === root.last ? 1 : root.frame + 1
    }
}
