import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import qs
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
        color: root.tint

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
