import QtQuick
import qs
import qs.modules.settings.model as Model

Item {
    id: root

    required property Model.FieldRow row

    readonly property bool titled: root.row.label !== ""

    implicitHeight: box.y + box.height + (below.visible ? below.implicitHeight + 4 : 0) + 6

    function settle(): void {
        if (root.visible && root.row.grabs)
            input.forceActiveFocus();
    }

    onVisibleChanged: root.settle()
    Component.onCompleted: root.settle()

    Row {
        id: title

        x: Theme.groupPadding
        height: root.titled ? Theme.groupHeight - 8 : 0
        visible: root.titled
        spacing: Theme.itemSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: text !== ""
            text: root.row.glyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: Theme.textOnSurfaceVariant
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.label
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: Theme.textOnSurface
        }
    }

    Rectangle {
        id: box

        x: Theme.groupPadding
        y: title.height + 2
        width: root.width - Theme.groupPadding * 2
        height: 30
        radius: root.row.live ? height / 2 : Theme.groupRadius
        color: Qt.alpha(Theme.surfaceContainerHighest, 0.5)
        border.width: 1
        border.color: root.row.error !== "" ? Theme.critical
            : input.activeFocus ? Theme.primary : Theme.outlineVariant

        Behavior on border.color {
            ColorAnimation { duration: Theme.animDuration }
        }

        Text {
            id: lens

            anchors.left: parent.left
            anchors.leftMargin: Theme.groupPadding
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.live
            width: root.row.live ? implicitWidth : 0
            text: Icons.search
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize - 1
            color: Theme.textOnSurfaceVariant
        }

        TextInput {
            id: input

            anchors.left: lens.right
            anchors.leftMargin: root.row.live ? Theme.itemSpacing : 0
            anchors.right: hint.left
            anchors.rightMargin: Theme.itemSpacing
            anchors.verticalCenter: parent.verticalCenter

            clip: true
            selectByMouse: true
            echoMode: root.row.secret ? TextInput.Password : TextInput.Normal
            inputMethodHints: Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
                | (root.row.secret ? Qt.ImhSensitiveData : 0)
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 1
            color: Theme.textOnSurface
            selectionColor: Theme.primary
            selectedTextColor: Theme.textOnPrimary

            onTextEdited: root.row.edit(text)
            onAccepted: root.row.commit()
            onActiveFocusChanged: {
                if (!input.activeFocus)
                    root.row.leave();
            }
            Keys.onEscapePressed: event => {
                root.row.cancel();
                event.accepted = true;
            }

            // Typing breaks a plain binding, and Escape has to bring the text back.
            Binding on text {
                value: root.row.text
            }

            Text {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                visible: input.text === ""
                text: root.row.placeholder
                elide: Text.ElideMiddle
                font: input.font
                color: Theme.outline
            }
        }

        Text {
            id: hint

            anchors.right: parent.right
            anchors.rightMargin: Theme.groupPadding
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.hint
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 3
            color: Theme.outline
        }
    }

    Text {
        id: below

        x: Theme.groupPadding
        anchors.top: box.bottom
        anchors.topMargin: 4
        visible: root.row.error !== ""
        text: root.row.error
        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize - 2
        color: Theme.critical
    }
}
