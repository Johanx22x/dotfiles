import QtQuick
import qs.modules.installer
import qs.themes.mac
import "../components"

// How many parts of the desktop have something to apply. A click goes to the
// page that does it.
Widget {
    id: root

    Component.onCompleted: InstallerState.checkIfStale()

    Rectangle {
        width: 34
        height: 34
        radius: 17
        color: Mac.film2

        Symbol { anchors.centerIn: parent; name: InstallerState.outstanding > 0 ? "update" : "check"; size: 18 }
    }
    Column {
        anchors.bottom: parent.bottom

        Label {
            text: InstallerState.outstanding > 0 ? InstallerState.outstanding : "None"
            size: InstallerState.outstanding > 0 ? 36 : 24
            font.weight: Font.DemiBold
        }
        Label { text: InstallerState.checking ? "Checking" : "updates"; size: 13; color: Qt.rgba(1, 1, 1, 0.66) }
    }
    MouseArea {
        anchors.fill: parent
        onClicked: InstallerState.openPage()
    }
}
