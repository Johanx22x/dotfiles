pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Shapes
import qs
import qs.modules
import qs.modules.wallpaper
import qs.themes.mac
import "../components"

// What opens under the gear at the top right of the carousel: whether the
// wallpaper changes by itself and how often, and how the carousel lays the
// wallpapers out.
//
// NOTHING HERE IS ITS OWN. Rotation is WallpaperRotation's, the same one the
// Wallpaper page of the settings shows, and the layout is the theme's
// `carousel` option, the same one its page of the settings shows. So the two
// places can never disagree.
Rectangle {
    id: root

    readonly property var layouts: [
        { value: "slices", label: "Slices" },
        { value: "grid", label: "Grid" },
        { value: "isometric", label: "Isometric" },
        { value: "honeycomb", label: "Honeycomb" }
    ]

    width: 364
    height: body.implicitHeight + 36
    radius: 16
    color: Qt.rgba(28 / 255, 30 / 255, 38 / 255, 0.95)
    border.width: 1
    border.color: Mac.edge

    // Clicks inside do not reach the carousel behind it.
    MouseArea {
        anchors.fill: parent
    }

    Column {
        id: body

        x: 18
        y: 18
        width: parent.width - 36
        spacing: 12

        Heading { text: "Rotation" }

        Item {
            width: parent.width
            height: 28

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Change automatically"
                font.weight: Font.DemiBold
            }

            Switch {
                id: rotating

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                checked: WallpaperRotation.rotating

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: WallpaperRotation.setRotation(!rotating.checked)
                }
            }
        }

        // Dimmed while rotation is off: the interval is kept and applies when
        // it comes back on.
        Item {
            width: parent.width
            height: 32
            enabled: WallpaperRotation.rotating
            opacity: enabled ? 1 : 0.4

            Label {
                anchors.verticalCenter: parent.verticalCenter
                text: "Every"
                font.weight: Font.DemiBold
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                RoundButton {
                    symbol: "minus"
                    fill: Mac.film2
                    enabled: WallpaperRotation.intervalIndex > 0
                    onClicked: WallpaperRotation.step(-1)
                }

                Label {
                    width: 64
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignHCenter
                    text: WallpaperRotation.intervalText
                    font.weight: Font.DemiBold
                }

                RoundButton {
                    symbol: "plus"
                    fill: Mac.film2
                    enabled: WallpaperRotation.intervalIndex < WallpaperRotation.intervals.length - 1
                    onClicked: WallpaperRotation.step(1)
                }
            }
        }

        Label {
            width: parent.width
            text: WallpaperRotation.rotating
                ? (WallpaperRotation.nextText || "Waiting for the timer to say when.")
                : "The wallpaper stays until you pick another."
            size: 12.5
            color: Mac.faint
            wrapMode: Text.Wrap
        }

        Rectangle {
            width: parent.width
            height: 1
            color: Mac.line
        }

        Heading { text: "Layout" }

        Grid {
            columns: 2
            spacing: 8

            Repeater {
                model: root.layouts

                Rectangle {
                    id: choice

                    required property var modelData
                    readonly property bool lit: Mac.carouselLayout === choice.modelData.value

                    width: (body.width - 8) / 2
                    height: glyph.height + caption.implicitHeight + 22
                    radius: 10
                    color: choice.lit ? Mac.film2 : pointer.containsMouse ? Mac.film : Qt.rgba(1, 1, 1, 0.04)
                    border.width: 1
                    border.color: choice.lit ? Theme.primary : "transparent"

                    LayoutGlyph {
                        id: glyph

                        x: 8
                        y: 8
                        width: parent.width - 16
                        height: width * 9 / 16
                        layout: choice.modelData.value
                    }

                    Label {
                        id: caption

                        anchors.horizontalCenter: parent.horizontalCenter
                        y: glyph.y + glyph.height + 6
                        text: choice.modelData.label
                        size: 12.5
                        font.weight: Font.DemiBold
                    }

                    MouseArea {
                        id: pointer

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Themes.setOption("carousel", choice.modelData.value)
                    }
                }
            }
        }
    }

    component Heading: Label {
        size: 11.5
        font.weight: Font.Bold
        font.capitalization: Font.AllUppercase
        font.letterSpacing: 0.6
        color: Mac.faint
    }

    // A small drawing of each layout, in the accent where the chosen one is.
    component LayoutGlyph: Rectangle {
        id: glyphRoot

        property string layout: "slices"

        radius: 6
        color: Qt.rgba(0, 0, 0, 0.28)
        clip: true

        // Slices: five slanted bars, the middle one wide.
        Repeater {
            model: glyphRoot.layout === "slices" ? [0.1, 0.22, 0.36, 0.66, 0.8] : []

            Shape {
                id: bar

                required property real modelData
                required property int index
                readonly property real wide: bar.index === 2 ? 0.28 : 0.1

                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer

                ShapePath {
                    strokeWidth: -1
                    fillColor: bar.index === 2 ? Theme.primary : Mac.film3
                    startX: glyphRoot.width * (bar.modelData + 0.04)
                    startY: glyphRoot.height * 0.18

                    PathLine { x: glyphRoot.width * (bar.modelData + bar.wide + 0.04); y: glyphRoot.height * 0.18 }
                    PathLine { x: glyphRoot.width * (bar.modelData + bar.wide); y: glyphRoot.height * 0.82 }
                    PathLine { x: glyphRoot.width * bar.modelData; y: glyphRoot.height * 0.82 }
                    PathLine { x: glyphRoot.width * (bar.modelData + 0.04); y: glyphRoot.height * 0.18 }
                }
            }
        }

        // Grid and isometric: the same cards, flat or turned into a floor.
        Item {
            visible: glyphRoot.layout === "grid" || glyphRoot.layout === "isometric"
            anchors.fill: parent

            transform: glyphRoot.layout === "isometric" ? [flatTurn, flatTip] : []

            Rotation {
                id: flatTurn

                origin.x: glyphRoot.width / 2
                origin.y: glyphRoot.height / 2
                axis { x: 0; y: 0; z: 1 }
                angle: -34
            }

            Rotation {
                id: flatTip

                origin.x: glyphRoot.width / 2
                origin.y: glyphRoot.height / 2
                axis { x: 1; y: 0; z: 0 }
                angle: 50
            }

            Grid {
                anchors.centerIn: parent
                columns: 4
                spacing: 3

                Repeater {
                    model: 12

                    Rectangle {
                        required property int index

                        width: glyphRoot.width * 0.19
                        height: width * 9 / 16
                        radius: 2
                        color: index === 5 ? Theme.primary : Mac.film3
                    }
                }
            }
        }

        // Honeycomb: two staggered rows of cells.
        Repeater {
            model: glyphRoot.layout === "honeycomb" ? 10 : 0

            HexShape {
                required property int index

                readonly property int column: index % 5
                readonly property int row: Math.floor(index / 5)

                width: glyphRoot.width * 0.22
                height: width * 0.866
                x: glyphRoot.width * 0.04 + column * width * 0.82
                y: glyphRoot.height * 0.1 + row * height * 1.06 + (column % 2 ? height * 0.53 : 0)
                color: index === 2 ? Theme.primary : Mac.film3
            }
        }
    }
}
