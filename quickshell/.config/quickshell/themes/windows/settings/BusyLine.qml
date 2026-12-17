// WinUI's indeterminate ProgressBar: something is being worked out, and nobody
// knows for how long.

import QtQuick
import qs
import qs.themes.windows

Item {
    id: root

    property bool running: false

    implicitHeight: Fluent.indicatorWidth
    visible: root.running
    clip: true

    Rectangle {
        id: runner

        width: parent.width / 3
        height: parent.height
        radius: height / 2
        color: Theme.primary

        NumberAnimation on x {
            running: root.running && root.visible
            loops: Animation.Infinite
            from: -runner.width
            to: root.width
            duration: 1500
            easing.type: Easing.InOutQuad
        }
    }
}
