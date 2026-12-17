// Who this session belongs to: the picture, or an initial where there is none.

import QtQuick
import Quickshell.Widgets
import qs
import qs.modules.settings
import qs.themes.mac
import "../components"

Rectangle {
    id: root

    signal clicked

    implicitHeight: 48
    radius: 8
    color: pointer.containsMouse ? Mac.film : "transparent"

    // The file keeps its name when the picture changes, so it has to be asked for again.
    function refresh(): void {
        photo.source = "";
        if (SessionInfo.hasAvatar)
            photo.source = `file://${SessionInfo.avatarPath}`;
    }

    Component.onCompleted: root.refresh()

    Connections {
        target: SessionInfo

        function onAvatarRevisionChanged(): void {
            root.refresh();
        }
    }

    ClippingRectangle {
        id: portrait
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 36
        height: 36
        radius: 18
        color: Theme.primary

        Label {
            anchors.centerIn: parent
            visible: photo.status !== Image.Ready
            text: SessionInfo.displayName.charAt(0).toUpperCase()
            size: 16
            font.weight: Font.DemiBold
            color: Theme.textOnPrimary
        }

        Image {
            id: photo
            anchors.fill: parent
            cache: false
            asynchronous: true
            sourceSize: Qt.size(96, 96)
            fillMode: Image.PreserveAspectCrop
        }
    }

    Column {
        x: portrait.x + portrait.width + 10
        width: parent.width - x - 8
        anchors.verticalCenter: parent.verticalCenter

        Label {
            width: parent.width
            text: SessionInfo.displayName
            size: 13.5
            font.weight: Font.DemiBold
        }

        Label {
            width: parent.width
            text: `${SessionInfo.user}@${SessionInfo.host}`
            size: 12
            font.weight: Font.Normal
            color: Mac.dim
        }
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
