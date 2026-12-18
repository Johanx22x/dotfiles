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

    // The two pictures crossfade as the wallpaper does: the one being left
    // stays underneath while the new one comes in over the recolour's time,
    // which is the wallpaper fade's (Theme.recolorDuration). A swap in one frame
    // made every pane flash under a picture that takes a second and a half.
    readonly property url wanted: root.path === "" ? ""
        : root.thumbFailed ? Config.wallpaperFullUrl(root.path) : Config.wallpaperThumbUrl(root.path)
    onWantedChanged: {
        if (picture.status === Image.Ready)
            previous.source = picture.source;
        picture.opacity = 0;
        picture.source = root.wanted;
    }

    Item {
        id: pictures

        width: Math.ceil(root.width / root.division)
        height: Math.ceil(root.height / root.division)
        visible: false
        layer.enabled: true

        Image {
            id: previous

            anchors.fill: parent
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            visible: previous.source.toString() !== "" && picture.opacity < 1
        }

        Image {
            id: picture

            anchors.fill: parent
            sourceSize.width: 960
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: 0
            Component.onCompleted: picture.source = root.wanted
            onStatusChanged: {
                if (picture.status === Image.Error && !root.thumbFailed)
                    root.thumbFailed = true;
                else if (picture.status === Image.Ready)
                    reveal.restart();
            }

            NumberAnimation on opacity {
                id: reveal

                running: false
                to: 1
                // Straight in the first time: there is nothing to fade from.
                duration: previous.source.toString() === "" ? 0 : Theme.recolorDuration
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Theme.recolorCurve
            }
        }
    }

    MultiEffect {
        width: pictures.width
        height: pictures.height
        scale: root.division
        transformOrigin: Item.TopLeft
        source: pictures
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 16
        blur: root.strength
        saturation: 0.25
        layer.enabled: true
        layer.smooth: true
        visible: picture.status === Image.Ready || previous.status === Image.Ready
    }
}
