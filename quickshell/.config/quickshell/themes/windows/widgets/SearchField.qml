// A field to search with.

import QtQuick
import qs
import qs.themes.windows

Item {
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

    implicitHeight: Fluent.controlHeight

    Rectangle {
        id: box

        anchors.fill: parent

        radius: Fluent.controlRadius
        antialiasing: true

        color: root.focused
            ? Qt.alpha(Theme.surface, 0.702)   // ControlFillColorInputActive #B31E1E1E
            : (pointer.containsMouse ? Fluent.fillHover : Fluent.fillRest)

        border.width: 1
        border.color: Theme.outlineVariant

        // THE BOTTOM EDGE IS THE ONE THAT CARRIES THE STATE.
        // TextControlElevationBorderBrush puts its strong stop at the BOTTOM --
        // the opposite end from the ControlElevationBorderBrush every button
        // uses -- so a resting field already has a brighter line under it than
        // around it. Focus turns that line accent and doubles it.
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: box.radius / 2
            anchors.rightMargin: box.radius / 2

            height: root.focused ? Fluent.focusUnderline : 1

            color: root.focused ? Theme.primary : Theme.outline
        }
    }

    // Behind the slot, so a click on the text itself still reaches the input --
    // a TextInput takes focus on press by itself. This one is for the padding
    // and the glyph, where there is nothing to click and a field that ignored
    // the pointer would read as a label.
    MouseArea {
        id: pointer

        anchors.fill: parent

        enabled: root.enabled
        hoverEnabled: true
        cursorShape: Qt.IBeamCursor

        onPressed: root.take()
    }

    Text {
        id: glass

        anchors.right: parent.right
        anchors.rightMargin: Fluent.fieldPaddingLeft
        anchors.verticalCenter: parent.verticalCenter

        // AT THE RIGHT END, which is where the Settings box has it and where
        // the search flyout's pill does not. Read off the photographs both
        // ways round.
        text: Icons.search
        font.family: Theme.fontFamily
        font.pointSize: Fluent.captionSize
        color: root.focused ? Theme.textOnSurface : Theme.textOnSurfaceVariant
    }

    // THE SLOT. TextControlThemePadding is 10,5,6,6; the 10 is `fieldPaddingLeft`.
    Item {
        anchors.left: parent.left
        anchors.leftMargin: Fluent.fieldPaddingLeft
        anchors.right: glass.left
        anchors.rightMargin: Theme.itemSpacing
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
}
