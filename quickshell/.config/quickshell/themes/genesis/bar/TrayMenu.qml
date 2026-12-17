// The menu of a tray icon. The core's MenuModel says what is in it.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import "../widgets"

Column {
    id: root

    required property var handle

    signal requestClose

    spacing: 2

    MenuModel {
        id: menu

        handle: root.handle
        onDone: root.requestClose()
    }

    MenuRow {
        visible: menu.nested
        label: "Back"
        glyph: Icons.chevronLeft
        onActivated: menu.back()
    }

    Repeater {
        model: menu.entries

        Item {
            id: entry

            required property var modelData

            implicitWidth: separator.visible ? Theme.popoutMinWidth : row.implicitWidth
            implicitHeight: separator.visible ? 9 : row.implicitHeight

            Rectangle {
                id: separator

                visible: entry.modelData.isSeparator
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 1
                color: Theme.outlineVariant
            }

            MenuRow {
                id: row

                visible: !entry.modelData.isSeparator
                label: entry.modelData.text ?? ""
                iconSource: entry.modelData.icon ?? ""
                enabled: entry.modelData.enabled
                trailing: entry.modelData.hasChildren
                checked: entry.modelData.checkState === Qt.Checked
                onActivated: menu.activate(entry.modelData)
            }
        }
    }
}
