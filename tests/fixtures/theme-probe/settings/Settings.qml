// The settings window, as the probe draws it: the names of the pages in a column
// and, beside it, every item of the current one as a strip with its kind on it.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs.components
import qs.modules.settings

FloatingWindow {
    id: root

    title: "Shell settings"
    implicitWidth: 700
    implicitHeight: 500
    color: "#000000"

    visible: SettingsState.isOpen
    onClosed: SettingsState.close()

    Column {
        id: names

        width: 160

        Repeater {
            model: SettingsModel.pages

            Text {
                id: name

                required property var modelData

                width: names.width
                height: 24
                text: name.modelData.title
                color: name.modelData === SettingsModel.current ? "#00ff00" : "#ffff00"

                MouseArea {
                    anchors.fill: parent
                    onClicked: SettingsModel.go(name.modelData.index)
                }
            }
        }
    }

    ScrollList {
        id: view

        x: names.width
        width: root.width - view.x
        height: root.height
        contentHeight: page.implicitHeight

        ItemList {
            id: page

            width: view.width
            items: SettingsModel.current?.items ?? []
        }
    }

    Component.onCompleted: console.log("theme-probe drew settings/Settings.qml")
}
