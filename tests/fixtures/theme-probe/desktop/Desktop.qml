// The desktop, as the probe draws it: one rectangle that says how many things the
// core handed it. Optional, so it is here because manifest.json lists it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.desktop

PanelWindow {
    id: root

    required property var modelData

    screen: root.modelData
    anchors.top: true
    anchors.left: true
    implicitWidth: 400
    implicitHeight: 200
    color: "#00ffff"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom

    Text {
        text: `PROBE DESKTOP ${DesktopWidgets.layoutOf(Config.screenKey(root.modelData)).length}`
        color: "#ff00ff"
        font.family: Theme.fontFamily
        font.pixelSize: 24
    }

    Component.onCompleted: console.log("theme-probe drew desktop/Desktop.qml")
}
