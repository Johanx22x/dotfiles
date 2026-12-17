// Something is being worked out.

import QtQuick
import QtQuick.Shapes
import qs.themes.mac

Item {
    id: root

    property bool running: false
    property int size: 16

    implicitWidth: root.size
    implicitHeight: root.size
    visible: root.running

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeColor: Mac.faint
            strokeWidth: 2
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap

            PathAngleArc {
                centerX: root.size / 2
                centerY: root.size / 2
                radiusX: root.size / 2 - 1
                radiusY: radiusX
                startAngle: 0
                sweepAngle: 270
            }
        }
    }

    RotationAnimation on rotation {
        running: root.visible
        loops: Animation.Infinite
        from: 0
        to: 360
        duration: 900
    }
}
