// A break inside a group: a line from edge to edge, where rows have a shorter one.

import QtQuick
import qs.modules.settings.model as Model
import qs.themes.mac

Drawing {
    id: root

    required property Model.Divider row

    lined: false
    plated: false
    implicitHeight: 1

    Rectangle {
        anchors.fill: parent
        visible: root.before !== ""
        color: Mac.edge
    }
}
