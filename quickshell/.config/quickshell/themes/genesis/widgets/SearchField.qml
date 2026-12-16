// A field to search with.

import QtQuick
import qs

Rectangle {
    id: root

    property alias text: input.text
    property alias focused: input.activeFocus
    property string placeholder: "Search"

    signal accepted
    signal escaped

    function clear(): void {
        input.text = "";
    }

    function take(): void {
        input.forceActiveFocus();
    }

    implicitHeight: Theme.groupHeight - 4

    radius: height / 2

    color: root.focused ? Theme.surfaceContainerHigh
        : mouse.containsMouse ? Qt.alpha(Theme.surfaceContainerHigh, 0.6)
        : Qt.alpha(Theme.surfaceContainerHigh, 0.35)

    border.width: 1
    border.color: root.focused ? Theme.primary : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    Behavior on border.color {
        ColorAnimation { duration: Theme.animDuration }
    }

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor
        onClicked: root.take()
    }

    Text {
        id: glyph

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter

        text: Icons.search
        font.family: Theme.fontFamily
        font.pointSize: Theme.iconSize
        color: root.focused ? Theme.primary : Theme.textOnSurfaceVariant

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }
    }

    // ---------------- The text ----------------
    Item {
        id: inputArea

        anchors.left: glyph.right
        anchors.leftMargin: Theme.itemSpacing
        anchors.right: clearButton.left
        anchors.rightMargin: 4
        anchors.top: parent.top
        anchors.bottom: parent.bottom

        TextInput {
            id: input

            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            color: Theme.textOnSurface
            selectionColor: Theme.primaryContainer
            selectedTextColor: Theme.textOnPrimaryContainer
            clip: true

            onAccepted: root.accepted()
            Keys.onEscapePressed: root.escaped()

            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: input.text === ""
                text: root.placeholder
                font: input.font
                color: Theme.outline
            }
        }
    }

    // Only there when it has something to do. A permanent clear button on an
    // empty field is a control that is disabled nine tenths of the time.
    Item {
        id: clearButton

        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter

        implicitWidth: root.height - 8
        implicitHeight: root.height - 8
        visible: root.text !== ""

        Text {
            anchors.centerIn: parent
            text: Icons.close
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize - 2
            color: clearMouse.containsMouse ? Theme.textOnSurface : Theme.outline

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }

        MouseArea {
            id: clearMouse

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            onClicked: {
                root.clear();
                root.take();
            }
        }
    }
}
