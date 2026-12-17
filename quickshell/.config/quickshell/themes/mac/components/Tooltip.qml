import QtQuick
import qs
import qs.components
import qs.themes.mac

Rectangle {
    id: root

    required property Tooltip row

    implicitWidth: label.width + 20
    implicitHeight: label.height + 10
    radius: 8
    color: Theme.surfaceContainerHigh
    border.width: 1
    border.color: Mac.edge

    Label {
        id: label

        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.row.maxWidth)
        text: root.row.text
        size: 13
        wrapMode: Text.Wrap
        elide: Text.ElideNone
    }
}
