import QtQuick
import qs
import qs.themes.mac

// An app's icon on the rounded tile every icon here shares, or bare when the
// option is off. One tile colour for all of them: Quickshell's ColorQuantizer
// reads files and not icon names, so the icon's own colour is not to be had.
Item {
    id: root

    property string icon: ""
    property int size: 40
    readonly property string url: root.icon === "" ? "" : Icons.resolve(root.icon)

    implicitWidth: root.size
    implicitHeight: root.size

    Rectangle {
        anchors.fill: parent
        visible: Mac.tiles
        radius: width * 0.24
        antialiasing: true

        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(Theme.surfaceContainerHighest, 1.25) }
            GradientStop { position: 1; color: Theme.surfaceContainerHigh }
        }
    }

    Image {
        id: picture

        anchors.centerIn: parent
        width: root.width * (Mac.tiles ? 0.76 : 1)
        height: width
        source: root.url
        // A size the icons really come in: asked for another, Qt resamples them
        // roughly and the edges show it.
        sourceSize: Qt.size(256, 256)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        mipmap: true
    }

    Symbol {
        anchors.centerIn: parent
        visible: root.url === "" || picture.status === Image.Error
        name: "window"
        size: root.width * 0.5
    }
}
