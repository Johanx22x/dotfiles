import QtQuick
import qs.components

// A thin bar over the content that fades when nobody scrolls. The press on it is
// the core's.
Item {
    id: root

    required property ScrollBar row

    implicitWidth: 10
    implicitHeight: 28

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: 2
        y: root.row.thumbY
        width: root.row.inUse ? 7 : 4
        height: root.row.thumbHeight
        radius: width / 2
        color: "#ffffff"
        opacity: root.row.inUse ? 0.5 : 0.22

        Behavior on width { NumberAnimation { duration: 140 } }
        Behavior on opacity { NumberAnimation { duration: 200 } }
    }
}
