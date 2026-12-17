import QtQuick
import QtQuick.Shapes
import qs.themes.mac

// One outline of Mac.symbols, at any size and in one colour.
Item {
    id: root

    property string name: ""
    property int size: 18
    property color color: Mac.ink
    property real weight: 2

    implicitWidth: root.size
    implicitHeight: root.size

    Shape {
        width: 24
        height: 24
        scale: root.size / 24
        transformOrigin: Item.TopLeft
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: root.color
            strokeWidth: root.weight
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin

            PathSvg {
                path: Mac.symbols[root.name] ?? ""
            }
        }
    }
}
