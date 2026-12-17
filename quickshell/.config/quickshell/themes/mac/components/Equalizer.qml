pragma ComponentBehavior: Bound

import QtQuick
import qs

// Four bars that move while something plays and stand still while it does not.
// They say that there is sound and not what it is like: reading the spectrum
// here would keep it running for a mark of twenty pixels.
Row {
    id: root

    property bool moving: Track.playing
    property color color: Theme.primary

    spacing: 2.5
    height: 16

    Repeater {
        model: [430, 560, 380, 500]

        Rectangle {
            id: bar

            required property int modelData
            property real level: 0.35

            anchors.verticalCenter: parent.verticalCenter
            width: 3
            height: root.height * bar.level
            radius: 1.5
            color: root.color

            SequentialAnimation on level {
                running: root.moving && root.visible
                loops: Animation.Infinite
                NumberAnimation { to: 1; duration: bar.modelData; easing.type: Easing.InOutSine }
                NumberAnimation { to: 0.25; duration: bar.modelData; easing.type: Easing.InOutSine }
            }
        }
    }
}
