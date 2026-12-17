// The search over every page.

import QtQuick
import qs
import qs.modules.settings
import qs.themes.mac
import "../components"

Rectangle {
    id: root

    implicitHeight: Math.max(30, input.implicitHeight + 12)
    radius: 8
    color: Mac.film
    border.width: input.activeFocus ? 2 : 0
    border.color: Theme.primary

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.IBeamCursor
        onPressed: input.forceActiveFocus()
    }

    Symbol {
        x: 9
        anchors.verticalCenter: parent.verticalCenter
        name: "search"
        size: 14
        color: Mac.dim
    }

    TextInput {
        id: input

        anchors.left: parent.left
        anchors.leftMargin: 30
        anchors.right: parent.right
        anchors.rightMargin: input.text === "" ? 10 : 30
        anchors.verticalCenter: parent.verticalCenter

        font.family: Theme.fontFamily
        font.pixelSize: Mac.px(13.5)
        color: Mac.ink
        selectionColor: Theme.primary
        selectedTextColor: Theme.textOnPrimary
        selectByMouse: true
        clip: true

        // The query is also emptied from outside, when a page is opened.
        Binding on text {
            value: SettingsState.query
        }

        onTextEdited: SettingsState.query = input.text
        onAccepted: if (SettingsModel.results.length > 0) SettingsModel.pick(SettingsModel.results[0])

        Keys.onEscapePressed: {
            if (SettingsState.query === "")
                SettingsState.close();
            else
                SettingsState.query = "";
        }

        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: input.text === ""
            text: "Search"
            size: 13.5
            font.weight: Font.Normal
            color: Mac.dim
        }
    }

    RoundButton {
        anchors.right: parent.right
        anchors.rightMargin: 5
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        visible: input.text !== ""
        symbol: "close"
        symbolSize: 11
        symbolColor: Mac.dim
        onClicked: SettingsState.query = ""
    }
}
