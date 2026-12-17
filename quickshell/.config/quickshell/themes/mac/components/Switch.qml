import QtQuick
import qs
import qs.themes.mac

// Draws a switch. Whoever uses it takes the click, because some rows are one
// target from side to side and some are not.
Rectangle {
    id: root

    property bool checked: false

    implicitWidth: 42
    implicitHeight: 26
    radius: height / 2
    color: root.checked ? Theme.primary : Mac.film2

    Behavior on color { ColorAnimation { duration: 180 } }

    Rectangle {
        x: root.checked ? root.width - width - 3 : 3
        y: 3
        width: root.height - 6
        height: width
        radius: width / 2
        color: "#ffffff"

        Behavior on x {
            NumberAnimation { duration: 180; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut }
        }
    }
}
