pragma ComponentBehavior: Bound

import Quickshell.Services.Notifications
import Quickshell.Widgets
import QtQuick
import qs
import qs.components
import qs.modules.dock
import qs.themes.mac

// A banner. A click on it dismisses it, the cross does the same and is there to
// say so, and the buttons are the ones the app sent.
Item {
    id: root

    required property NotificationCard row

    readonly property Notification note: root.row.notification
    readonly property var buttons: [...root.note.actions].filter(action => (action.text ?? "").trim() !== "" && action.identifier !== "default")
    readonly property bool more: body.truncated || root.row.expanded

    implicitHeight: inside.implicitHeight + 24

    HoverHandler {
        id: hover
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.row.dismiss()
    }

    Column {
        id: inside

        x: 14
        y: 12
        width: parent.width - 28
        spacing: 10

        Row {
            width: parent.width
            spacing: 12

            AppIcon {
                id: icon

                anchors.verticalCenter: root.row.expanded ? undefined : parent.verticalCenter
                visible: !picture.visible
                size: 40
                icon: root.note.appIcon || DockState.entryOf(root.note.desktopEntry || root.note.appName)?.icon || ""
            }
            ClippingRectangle {
                id: picture

                anchors.verticalCenter: root.row.expanded ? undefined : parent.verticalCenter
                visible: root.note.image !== "" && art.status === Image.Ready
                width: 40
                height: 40
                radius: 9.6
                color: "transparent"

                Image {
                    id: art

                    anchors.fill: parent
                    source: root.note.image
                    sourceSize: Qt.size(80, 80)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                }
            }

            Column {
                width: parent.width - 52
                anchors.verticalCenter: parent.verticalCenter

                Item {
                    width: parent.width
                    height: title.implicitHeight

                    Label {
                        id: title

                        width: parent.width - (open.visible ? open.width + 8 : 0)
                        text: root.note.summary || root.note.appName
                        font.weight: Font.DemiBold
                        color: root.row.critical ? "#ff6961" : Mac.ink
                    }
                    RoundButton {
                        id: open

                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: 20
                        height: 20
                        visible: root.more && hover.hovered
                        symbol: "forward"
                        symbolSize: 12
                        rotation: root.row.expanded ? -90 : 90
                        onClicked: root.row.toggleExpanded()
                    }
                }
                Label {
                    id: body

                    width: parent.width
                    visible: text !== ""
                    text: root.note.body
                    textFormat: Text.StyledText
                    size: 13
                    font.weight: Font.Normal
                    color: Mac.dim
                    wrapMode: Text.Wrap
                    maximumLineCount: root.row.expanded ? 12 : 2
                }
            }
        }

        Row {
            id: actions

            width: parent.width
            visible: root.buttons.length > 0
            spacing: 8

            Repeater {
                model: root.buttons

                PillButton {
                    required property NotificationAction modelData

                    width: (actions.width - (root.buttons.length - 1) * 8) / root.buttons.length
                    implicitHeight: 30
                    text: modelData.text
                    size: 13
                    onClicked: modelData.invoke()
                }
            }
        }
    }

    RoundButton {
        x: -7
        y: -7
        width: 24
        height: 24
        visible: hover.hovered
        symbol: "close"
        symbolSize: 11
        fill: Theme.surfaceContainerHighest
        hoverFill: Theme.surfaceContainerHighest
        onClicked: root.row.dismiss()
    }
}
