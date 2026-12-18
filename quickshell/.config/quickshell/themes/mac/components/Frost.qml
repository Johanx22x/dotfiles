import QtQuick
import QtQuick.Effects
import qs
import qs.modules.wallpaper

// The wallpaper, blurred, the size of a monitor. A piece of glass shows the part
// of it that is behind the glass.
//
// WHY IT IS DRAWN HERE AND NOT BY THE COMPOSITOR. niri cuts the blur of a layer
// surface by a rectangle, so a rounded panel shows square corners of blur. The
// price of drawing it is that the glass shows the wallpaper and never the
// windows between the two. docs/adr/0005 has the rest.
//
// IT IS BLURRED AT A SIXTH OF THE SIZE and stretched: a blurred picture has no
// detail to lose, and the cost is a texture of 427 by 240.
Item {
    id: root

    property real strength: 0.9
    readonly property int division: 6
    // By path and not through the library's list: the wallpaper on screen may be
    // one that is not in the folder the picker shows. Each monitor's own, by
    // its connector name; the primary's when none is given.
    property string screenName: ""
    readonly property string path: root.screenName === ""
        ? WallpaperLibrary.currentPath : WallpaperLibrary.pathFor(root.screenName)

    // The thumbnail serves a still picture and a live wallpaper alike. It may
    // not have been made yet, and then the picture itself does.
    property bool thumbFailed: false
    onPathChanged: root.thumbFailed = false

    Image {
        id: picture

        width: Math.ceil(root.width / root.division)
        height: Math.ceil(root.height / root.division)
        source: root.path === "" ? ""
            : root.thumbFailed ? Config.wallpaperFullUrl(root.path) : Config.wallpaperThumbUrl(root.path)
        sourceSize.width: 960
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: false
        layer.enabled: true
        onStatusChanged: if (picture.status === Image.Error && !root.thumbFailed)
            root.thumbFailed = true
    }

    MultiEffect {
        width: picture.width
        height: picture.height
        scale: root.division
        transformOrigin: Item.TopLeft
        source: picture
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 16
        blur: root.strength
        saturation: 0.25
        layer.enabled: true
        layer.smooth: true
        visible: picture.status === Image.Ready
    }
}
