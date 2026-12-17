// One answer of the search: the setting, and where it is.

import QtQuick
import qs.modules.settings
import qs.themes.mac
import "../components"

Item {
    id: root

    required property var hit
    property bool first: false

    readonly property bool sectioned: root.hit.section !== "" && root.hit.section !== root.hit.pageTitle

    signal clicked

    implicitHeight: words.implicitHeight + 18

    Rectangle {
        x: 46
        width: parent.width - x - 14
        height: 1
        visible: !root.first
        color: Mac.line
    }

    Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        radius: 8
        visible: pointer.containsMouse
        color: Mac.film
    }

    Tile {
        x: 14
        anchors.verticalCenter: parent.verticalCenter
        title: root.hit.pageTitle
        glyph: SettingsModel.pages[root.hit.page]?.glyph ?? ""
    }

    Column {
        id: words
        x: 46
        width: go.x - x - 12
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Label {
            width: parent.width
            text: root.hit.label
        }

        Label {
            width: parent.width
            text: root.sectioned ? `${root.hit.pageTitle} › ${root.hit.section}` : root.hit.pageTitle
            size: 12.5
            font.weight: Font.Normal
            color: Mac.dim
        }
    }

    Symbol {
        id: go
        x: parent.width - width - 14
        anchors.verticalCenter: parent.verticalCenter
        name: "forward"
        size: 16
        color: Mac.dim
    }

    MouseArea {
        id: pointer
        anchors.fill: parent
        hoverEnabled: true
        onClicked: root.clicked()
    }
}
