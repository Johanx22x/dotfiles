// Who is logged in, at the top of the rail, and the way to their page.

import QtQuick
import QtQuick.Effects
import qs
import qs.modules.settings

Rectangle {
    id: root

    property bool selected: false

    signal clicked

    // Emptied and set again when the picture changes: the path stays the same, and
    // an Image does not load a source it already has.
    property string avatarSource: ""

    function reload(): void {
        root.avatarSource = "";
        root.avatarSource = `file://${SessionInfo.avatarPath}`;
    }

    Component.onCompleted: root.reload()

    Connections {
        target: SessionInfo

        function onAvatarPathChanged(): void {
            root.reload();
        }

        function onAvatarRevisionChanged(): void {
            root.reload();
        }
    }

    implicitHeight: 56

    radius: Theme.cardRadius

    color: root.selected ? Theme.primaryContainer
        : mouse.containsMouse ? Theme.surfaceContainerHigh
        : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    Row {
        anchors.left: parent.left
        anchors.leftMargin: 8
        anchors.right: parent.right
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.itemSpacing

        Rectangle {
            id: avatar

            anchors.verticalCenter: parent.verticalCenter
            width: 38
            height: 38
            radius: height / 2

            color: root.selected ? Theme.primary : Theme.primaryContainer

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }

            Text {
                anchors.centerIn: parent
                visible: picture.status !== Image.Ready
                text: SessionInfo.user.charAt(0).toUpperCase()
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize + 4
                font.weight: Font.Bold
                color: root.selected ? Theme.textOnPrimary : Theme.textOnPrimaryContainer

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }

            // ROUND, AND THAT TAKES AN EFFECT. An Image is a rectangle: put
            // inside a rounded parent it keeps its own square corners, and
            // `clip` does not help because it clips to the bounding box and
            // not to the curve. The first version of this used MultiEffect
            // with only maskSpreadAtMin set, and the result was a perfectly
            // square photograph sitting in a circular hole.
            //
            // What was missing is maskThresholdMin. Without it the mask is
            // cut at a hard step at zero, which for a fully opaque mask
            // texture means everything passes and nothing is masked at all.
            // The pair below -- 0.5 and 1.0 -- is copied verbatim from
            // the wallpaper carousel, which took it from widgets/CornerWedge.qml, where
            // the note says the spread is what keeps the antialiasing on the
            // cut edge instead of throwing it away.
            //
            // The mask is a Rectangle with a colour and its own layer, not an
            // Item wrapping one: the layer texture comes from the item the
            // property is set on, so a bare wrapper renders an empty mask.
            Image {
                id: picture

                anchors.fill: parent
                source: root.avatarSource
                // The picture is reloaded by asking for the same URL again, and Qt's
                // pixmap cache would answer with the old one.
                cache: false
                fillMode: Image.PreserveAspectCrop
                // Asked for at twice the size it is drawn at, so it stays
                // sharp on a scaled output without a 1024px portrait being
                // held in memory to be shown at 38.
                sourceSize.width: width * 2
                sourceSize.height: height * 2
                smooth: true

                // A missing file is the normal case here, not an error.
                visible: false
                layer.enabled: true
            }

            Rectangle {
                id: pictureMask

                anchors.fill: parent
                radius: height / 2
                antialiasing: true
                color: "black"

                visible: false
                layer.enabled: true
            }

            MultiEffect {
                anchors.fill: parent
                source: picture
                visible: picture.status === Image.Ready
                maskEnabled: true
                maskSource: pictureMask
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
            }
        }

        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - avatar.width - parent.spacing
            spacing: 1

            Text {
                width: parent.width
                text: SessionInfo.displayName
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize
                font.weight: Font.Bold
                color: root.selected ? Theme.textOnPrimaryContainer : Theme.textOnSurface

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }

            Text {
                width: parent.width
                text: `${SessionInfo.user}@${SessionInfo.host}`
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize - 3
                color: root.selected ? Theme.textOnPrimaryContainer : Theme.textOnSurfaceVariant

                Behavior on color {
                    ColorAnimation { duration: Theme.recolorDuration }
                }
            }
        }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
