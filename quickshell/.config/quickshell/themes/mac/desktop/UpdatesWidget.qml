pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.installer
import qs.modules.packages
import qs.themes.mac
import "../components"

// What has something newer: the packages from the repositories, the ones
// from the AUR, and the parts of the desktop the installer would apply. A
// click goes to the installer's page; the packages are updated from a
// terminal, never from here.
Widget {
    id: root

    Component.onCompleted: {
        InstallerState.checkIfStale();
        PackageUpdates.watch();
    }
    Component.onDestruction: PackageUpdates.unwatch()

    readonly property var rows: [
        { name: "Packages", count: PackageUpdates.repo },
        { name: "AUR", count: PackageUpdates.aur },
        { name: "Desktop", count: InstallerState.outstanding }
    ]
    readonly property bool busy: InstallerState.checking || PackageUpdates.checking

    Label {
        id: title

        text: "Updates"
        size: 13
        font.weight: Font.DemiBold
        color: Mac.quiet
    }
    Symbol {
        anchors.right: parent.right
        anchors.verticalCenter: title.verticalCenter
        name: root.busy ? "update" : PackageUpdates.failed ? "close" : "check"
        size: 15
        color: Mac.quiet
    }

    Column {
        anchors.bottom: parent.bottom
        width: parent.width
        spacing: 4

        Repeater {
            model: root.rows

            Item {
                id: row

                required property var modelData

                width: parent.width
                height: name.implicitHeight

                Label { id: name; text: row.modelData.name; size: 13 }
                Label {
                    anchors.right: parent.right
                    // A dash and not 0 when it could not be asked.
                    text: row.modelData.count < 0 ? "–" : row.modelData.count
                    size: 13
                    font.weight: Font.DemiBold
                    font.features: ({ tnum: 1 })
                    color: row.modelData.count > 0 ? Mac.ink : Mac.quiet
                }
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: InstallerState.openPage()
    }
}
