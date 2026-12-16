// The menu of a tray icon, as a Windows menu flyout: every item as wide as the widest,
// so that the plate under the pointer always reaches both edges, and separators that
// run the whole way across. The core's MenuModel says what is in it.
//
// A submenu replaces the menu instead of opening beside it, with a way back on top.
// Windows would cascade. This is inside the bar's one popout, and it has no second
// window to open.

pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import "../widgets"

ColumnLayout {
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
        Layout.fillWidth: true
        visible: menu.nested
        label: "Back"
        glyph: Icons.chevronLeft
        onActivated: menu.back()
    }

    Repeater {
        model: menu.entries

        Loader {
            id: entry

            required property var modelData

            Layout.fillWidth: true
            sourceComponent: entry.modelData.isSeparator ? separator : row

            Component {
                id: separator

                Rectangle {
                    implicitHeight: 1
                    color: Theme.outlineVariant
                }
            }

            Component {
                id: row

                MenuRow {
                    label: entry.modelData.text
                    iconSource: entry.modelData.icon
                    enabled: entry.modelData.enabled
                    trailing: entry.modelData.hasChildren
                    checked: entry.modelData.checkState !== Qt.Unchecked
                    onActivated: menu.activate(entry.modelData)
                }
            }
        }
    }
}
