pragma ComponentBehavior: Bound

import QtQuick
import Quickshell.Widgets
import qs
import qs.modules.dock
import qs.modules.launcher
import qs.themes.mac
import "../components"

// One result: an app, a command or something that was copied.
Rectangle {
    id: root

    property string kind: "apps"
    property var entry: null
    property bool current: false
    signal hovered(area: MouseArea)
    signal chosen

    readonly property bool picture: root.kind === "clipboard" && (root.entry?.isImage ?? false)
    readonly property bool running: root.kind === "apps"
        && DockState.items.some(item => item.running && item.id === root.entry?.id)

    readonly property string title: {
        if (root.kind !== "clipboard")
            return root.entry?.name ?? "";
        const preview = root.entry?.preview ?? "";
        return root.picture ? preview.replace(/^\[\[ binary data /, "").replace(/ \]\]$/, "")
            : preview.replace(/\s+/g, " ").trim();
    }

    readonly property string note: {
        switch (root.kind) {
        case "commands":  return root.entry?.description ?? "";
        case "clipboard": return root.current ? "Copy" : "";
        }
        return root.running ? "Open" : "";
    }

    radius: 11
    color: root.current ? Mac.film2 : "transparent"

    Loader {
        id: sign

        x: 12
        anchors.verticalCenter: parent.verticalCenter
        sourceComponent: root.kind === "apps" ? appIcon
            : root.kind === "commands" ? commandSign
            : root.picture ? copiedPicture : copiedText
    }

    Component {
        id: appIcon

        AppIcon {
            icon: root.entry?.icon ?? ""
            size: 34
        }
    }

    // The core names a command's sign as a glyph of the shell's own font.
    Component {
        id: commandSign

        Rectangle {
            implicitWidth: 34
            implicitHeight: 34
            radius: 8
            color: Mac.film2

            Text {
                anchors.centerIn: parent
                text: root.entry?.glyph ?? ""
                font.family: Config.fontFamily
                font.pixelSize: 18
                color: Mac.ink
            }
        }
    }

    Component {
        id: copiedText

        Item {
            implicitWidth: 34
            implicitHeight: 34

            Symbol {
                anchors.centerIn: parent
                name: "clipboard"
                size: 20
                color: Mac.dim
            }
        }
    }

    Component {
        id: copiedPicture

        ClippingRectangle {
            implicitWidth: 60
            implicitHeight: 34
            radius: 6
            color: Mac.film

            ClipboardImage {
                id: decoded

                entry: root.entry
            }

            Image {
                anchors.fill: parent
                source: decoded.source
                sourceSize: Qt.size(120, 68)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }
    }

    // A command says more than its name, so its name does not take the row.
    Label {
        id: name

        anchors.left: sign.right
        anchors.leftMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        width: root.kind === "commands" ? Math.min(implicitWidth, room) : room
        text: root.title
        color: root.picture ? Mac.dim : Mac.ink

        readonly property real room: root.width - sign.x - sign.width - 14 - 12
            - (root.kind !== "commands" && note.text !== "" ? note.implicitWidth + 14 : 0)
    }

    Label {
        id: note

        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: root.kind === "commands"
            ? Math.max(0, Math.min(implicitWidth, name.room - name.width - 20)) : implicitWidth
        text: root.note
        size: 13
        color: Mac.dim
    }

    MouseArea {
        id: pointer

        anchors.fill: parent
        hoverEnabled: true
        onEntered: root.hovered(pointer)
        onPositionChanged: root.hovered(pointer)
        onClicked: root.chosen()
    }
}
