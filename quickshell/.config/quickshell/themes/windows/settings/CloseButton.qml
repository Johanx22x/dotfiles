// The title bar's close button, 46 by 32 and flush with the corner of the window.
// The other two are missing because nothing here could answer them.
//
// Red under the pointer, which everybody knows about it. Windows' own red is in no
// scheme, so it is the critical colour.

import QtQuick
import qs
import qs.themes.windows

Rectangle {
    id: root

    signal clicked

    implicitWidth: Fluent.captionButtonWidth
    implicitHeight: Fluent.captionButtonHeight
    // A square corner would paint over the window's rounded one.
    topRightRadius: Fluent.overlayRadius
    color: !pointer.containsMouse ? "transparent"
        : pointer.pressed ? Qt.alpha(Theme.critical, 0.7) : Theme.critical

    Text {
        anchors.centerIn: parent
        text: Icons.close
        font.family: Theme.fontFamily
        font.pointSize: Fluent.captionGlyphSize
        color: pointer.containsMouse ? Theme.textOnCritical : Theme.textOnSurface
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
