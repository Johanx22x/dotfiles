// The coloured tile a page is known by, in the sidebar and in the results of a search.

import QtQuick

Rectangle {
    id: root

    property string title: ""
    property string glyph: ""

    readonly property var colours: ({
        "User": "#5b7bd6",
        "Appearance": "#7a5bd6",
        "Wallpaper": "#3c9bb5",
        "Bar": "#3a3f55",
        "Notifications": "#d9566f",
        "Display": "#4a86d8",
        "Sound": "#c9568f",
        "Recording": "#d9663f",
        "Input": "#6b7183",
        "Network": "#4a86d8",
        "Bluetooth": "#3f6fe0",
        "Apps": "#4f9a6a",
        "Keybinds": "#6b7183",
        "Updates": "#6b7183",
        "About": "#6b7183"
    })

    implicitWidth: 22
    implicitHeight: 22
    radius: 6
    color: root.colours[root.title] ?? "#6b7183"

    Glyph {
        anchors.centerIn: parent
        text: root.glyph
        size: 13
    }
}
