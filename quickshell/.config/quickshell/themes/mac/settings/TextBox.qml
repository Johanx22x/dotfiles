// The box somebody types in. The field keeps the draft; this hands it every change.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Rectangle {
    id: root

    required property Model.FieldRow field

    readonly property int hints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase

    implicitHeight: Math.max(30, input.implicitHeight + 12)
    radius: 8
    color: Qt.rgba(0, 0, 0, 0.19)
    border.width: input.activeFocus ? 2 : 1
    border.color: root.field.error !== "" ? Mac.red : input.activeFocus ? Theme.primary : Mac.line

    // A field that appeared because of a click is typed into at once.
    function grab(): void {
        if (root.visible && root.field?.grabs)
            input.forceActiveFocus();
    }

    Component.onCompleted: root.grab()
    onVisibleChanged: root.grab()

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: input.forceActiveFocus()
    }

    Symbol {
        id: lens
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        visible: root.field.live
        name: "search"
        size: 14
        color: Mac.dim
    }

    TextInput {
        id: input

        anchors.left: parent.left
        anchors.leftMargin: root.field.live ? 30 : 10
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        font.family: Theme.fontFamily
        font.pixelSize: Mac.px(13.5)
        color: Mac.ink
        selectionColor: Theme.primary
        selectedTextColor: Theme.textOnPrimary
        selectByMouse: true
        clip: true
        echoMode: root.field.secret ? TextInput.Password : TextInput.Normal
        inputMethodHints: root.field.secret ? root.hints | Qt.ImhSensitiveData : root.hints

        Binding on text {
            value: root.field.text
        }

        onTextEdited: root.field.edit(input.text)
        onAccepted: root.field.commit()
        onActiveFocusChanged: if (!input.activeFocus) root.field?.leave()
        Keys.onEscapePressed: root.field.cancel()

        Label {
            width: parent.width
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: root.field.placeholder
            size: 13.5
            font.weight: Font.Normal
            color: Mac.dim
        }
    }
}
