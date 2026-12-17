// Whose desktop this is, at the top of the navigation pane: a portrait of 60 with
// the name beside it. In Windows it is not an entry and here it is, because it
// opens the User page, so it has the highlight of one.

import QtQuick
import QtQuick.Effects
import qs
import qs.modules.settings
import qs.themes.windows

NavPill {
    id: root

    implicitHeight: Fluent.userAvatar

    // The file changes under a path that does not, so the picture is let go and
    // asked for again.
    function reload(): void {
        picture.source = "";
        picture.source = `file://${SessionInfo.avatarPath}`;
    }

    Component.onCompleted: root.reload()

    Connections {
        target: SessionInfo

        function onAvatarRevisionChanged(): void {
            root.reload();
        }

        function onAvatarPathChanged(): void {
            root.reload();
        }
    }

    Item {
        id: portrait

        x: (Fluent.navIconColumn - Fluent.navIcon) / 2
        width: Fluent.userAvatar
        height: Fluent.userAvatar

        Rectangle {
            anchors.fill: parent
            radius: height / 2
            visible: picture.status !== Image.Ready
            color: Theme.primary

            Text {
                anchors.centerIn: parent
                text: SessionInfo.displayName.charAt(0).toUpperCase()
                font.family: Theme.fontFamily
                font.pointSize: Fluent.subtitleSize
                font.weight: Fluent.strongWeight
                color: Theme.textOnPrimary
            }
        }

        Image {
            id: picture

            anchors.fill: parent
            // With the cache the second request is answered with the old picture.
            cache: false
            fillMode: Image.PreserveAspectCrop
            sourceSize: Qt.size(width * 2, height * 2)
            visible: false
            layer.enabled: true
        }

        Rectangle {
            id: circle

            anchors.fill: parent
            radius: height / 2
            visible: false
            layer.enabled: true
        }

        // An Image has square corners whatever it is put in.
        MultiEffect {
            anchors.fill: parent
            visible: picture.status === Image.Ready
            source: picture
            maskEnabled: true
            maskSource: circle
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1.0
        }
    }

    Column {
        anchors.left: portrait.right
        anchors.leftMargin: Fluent.cardIconGap
        anchors.right: parent.right
        anchors.rightMargin: Fluent.cardPadding
        anchors.verticalCenter: parent.verticalCenter

        Text {
            width: parent.width
            text: SessionInfo.displayName
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Fluent.bodySize
            font.weight: Fluent.strongWeight
            color: Theme.textOnSurface
        }

        Text {
            width: parent.width
            text: `${SessionInfo.user}@${SessionInfo.host}`
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Fluent.captionSize
            color: Theme.textOnSurfaceVariant
        }
    }
}
