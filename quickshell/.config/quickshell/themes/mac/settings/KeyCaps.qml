// The keys of a shortcut, each on its own cap.

pragma ComponentBehavior: Bound

import QtQuick
import qs.themes.mac
import "../components"

Row {
    id: root

    property var keys: []

    spacing: 4

    Repeater {
        model: root.keys

        Rectangle {
            id: cap

            required property string modelData

            width: Math.max(height, name.implicitWidth + 14)
            height: Math.max(24, name.implicitHeight + 8)
            radius: 6
            color: Mac.film2
            border.width: 1
            border.color: Mac.line

            Label {
                id: name
                anchors.centerIn: parent
                text: cap.modelData
                size: 12
            }
        }
    }
}
