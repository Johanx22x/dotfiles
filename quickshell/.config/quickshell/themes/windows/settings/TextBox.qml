// WinUI's TextBox around a FieldRow: 32 tall at radius 4, and when it has the
// keyboard its fill goes dark instead of light and two pixels of accent run along
// the bottom. None of it fades, because in Windows it does not.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows

Rectangle {
    id: root

    required property Model.FieldRow field

    readonly property bool refused: root.field.error !== ""

    implicitHeight: Fluent.controlHeight
    radius: Fluent.controlRadius
    color: input.activeFocus ? Qt.alpha(Theme.surface, 0.702)
        : over.hovered ? Fluent.fillHover : Theme.surfaceContainerHighest
    border.width: 1
    border.color: root.refused ? Theme.critical : Theme.outlineVariant

    // It was put on screen by a click, and that click meant typing.
    function takeKeyboard(): void {
        if (root.visible && root.field.grabs)
            input.forceActiveFocus();
    }

    onVisibleChanged: root.takeKeyboard()
    Component.onCompleted: root.takeKeyboard()

    HoverHandler {
        id: over

        cursorShape: Qt.IBeamCursor
    }

    TapHandler {
        onTapped: input.forceActiveFocus()
    }

    Rectangle {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.leftMargin: 2
        anchors.rightMargin: 2
        height: input.activeFocus ? Fluent.focusUnderline : 1
        color: root.refused ? Theme.critical : input.activeFocus ? Theme.primary : Theme.outline
    }

    TextInput {
        id: input

        anchors.fill: parent
        anchors.leftMargin: Fluent.fieldPaddingLeft
        anchors.rightMargin: Fluent.fieldPaddingLeft + (lens.visible ? lens.width + 8 : 0)
        verticalAlignment: TextInput.AlignVCenter

        clip: true
        selectByMouse: true
        echoMode: root.field.secret ? TextInput.Password : TextInput.Normal
        inputMethodHints: root.field.secret
            ? Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
            : Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
        color: Theme.textOnSurface
        selectionColor: Theme.primary
        selectedTextColor: Theme.textOnPrimary

        // Typing would break a plain binding, and Escape puts the old text back.
        Binding on text {
            value: root.field.text
        }

        onTextEdited: root.field.edit(text)
        onAccepted: root.field.commit()
        onActiveFocusChanged: {
            if (!activeFocus)
                root.field.leave();
        }
        Keys.onEscapePressed: root.field.cancel()
    }

    Text {
        anchors.fill: input
        verticalAlignment: Text.AlignVCenter
        visible: input.text === ""
        text: root.field.placeholder
        elide: Text.ElideRight
        font: input.font
        color: Theme.textOnSurfaceVariant
    }

    Text {
        id: lens

        anchors.right: parent.right
        anchors.rightMargin: Fluent.fieldPaddingLeft
        anchors.verticalCenter: parent.verticalCenter
        visible: root.field.live
        text: Icons.search
        font.family: Theme.fontFamily
        font.pointSize: Fluent.captionSize
        color: Theme.textOnSurfaceVariant
    }
}
