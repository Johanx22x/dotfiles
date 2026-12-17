import QtQuick
import QtQuick.Shapes
import qs
import qs.themes.mac

// A reading as an arc from the top, with whatever is put inside it.
Item {
    id: root

    property real value: 0
    property color color: Theme.primary
    property real thickness: root.width * 0.09
    default property alias content: middle.data

    property real shown: Math.max(0, Math.min(1, root.value))
    Behavior on shown {
        NumberAnimation { duration: 400; easing.type: Easing.OutCubic }
    }

    implicitWidth: 72
    implicitHeight: root.width

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: Mac.film2
            strokeWidth: root.thickness
            fillColor: "transparent"

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2
                radiusY: radiusX
                startAngle: 0
                sweepAngle: 360
            }
        }

        ShapePath {
            strokeColor: root.shown > 0.002 ? root.color : "transparent"
            strokeWidth: root.thickness
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.width / 2
                centerY: root.height / 2
                radiusX: (root.width - root.thickness) / 2
                radiusY: radiusX
                startAngle: -90
                sweepAngle: 359.9 * root.shown
            }
        }
    }

    Item {
        id: middle

        anchors.fill: parent
    }
}
