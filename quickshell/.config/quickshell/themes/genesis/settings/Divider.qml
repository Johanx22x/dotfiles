import QtQuick
import qs
import qs.modules.settings.model as Model

Item {
    id: root

    required property Model.Divider row

    implicitHeight: 9

    Rectangle {
        x: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        width: root.width - Theme.groupPadding * 2
        height: 1
        color: Theme.outlineVariant
    }
}
