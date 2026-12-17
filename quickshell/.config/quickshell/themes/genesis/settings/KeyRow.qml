import QtQuick
import qs
import qs.modules.settings.model as Model

Rectangle {
    id: root

    required property Model.KeyRow row

    implicitHeight: Theme.groupHeight
    radius: Theme.groupRadius
    color: mouse.containsMouse || root.row.capturing ? Theme.surfaceContainerHigh : "transparent"

    onActiveFocusChanged: {
        if (!root.activeFocus)
            root.row?.cancel();
    }
    onVisibleChanged: {
        if (!root.visible)
            root.row?.cancel();
    }

    Keys.onPressed: event => {
        if (!root.row.capturing)
            return;
        event.accepted = true;
        root.row.press(event.key, event.isAutoRepeat);
    }

    Row {
        id: labelRow

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.itemSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.glyph !== ""
            text: root.row.glyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: Theme.textOnSurfaceVariant
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.row.label
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: Theme.textOnSurface
        }
    }

    Rectangle {
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        implicitWidth: prompt.implicitWidth + Theme.groupPadding * 2
        implicitHeight: Theme.groupHeight - 8
        radius: height / 2
        color: root.row.capturing ? Theme.primaryContainer : "transparent"
        border.width: root.row.capturing ? 0 : 1
        border.color: Theme.outlineVariant

        Text {
            id: prompt

            anchors.centerIn: parent
            text: root.row.prompt
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 1
            color: root.row.capturing ? Theme.textOnPrimaryContainer : Theme.textOnSurfaceVariant
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            if (root.row.capturing) {
                root.row?.cancel();
                return;
            }
            root.row.start();
            root.forceActiveFocus();
        }
    }
}
