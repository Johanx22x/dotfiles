import QtQuick
import QtQuick.Shapes
import qs

// A dashed outline: a place something can go.
Item {
    id: root

    property real radius: 12
    property bool lit: false
    property real weight: 1.5

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.lit ? Theme.primary : Qt.rgba(1, 1, 1, 0.45)
            strokeWidth: root.weight
            strokeStyle: ShapePath.DashLine
            dashPattern: [4, 3]
            fillColor: root.lit ? Qt.alpha(Theme.primary, 0.12) : "transparent"

            PathRectangle {
                x: 1
                y: 1
                width: root.width - 2
                height: root.height - 2
                radius: root.radius
            }
        }
    }
}
