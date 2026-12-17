import QtQuick
import QtQuick.Shapes

// A hexagon with its flat sides up and down, filling its box.
Shape {
    id: root

    property color color: "white"

    preferredRendererType: Shape.CurveRenderer

    ShapePath {
        strokeWidth: -1
        fillColor: root.color
        startX: root.width * 0.25
        startY: 0

        PathLine { x: root.width * 0.75; y: 0 }
        PathLine { x: root.width; y: root.height / 2 }
        PathLine { x: root.width * 0.75; y: root.height }
        PathLine { x: root.width * 0.25; y: root.height }
        PathLine { x: 0; y: root.height / 2 }
        PathLine { x: root.width * 0.25; y: 0 }
    }
}
