// The dock, as the probe draws it: one rectangle that says how many things the
// core handed it. Optional, so it is here because manifest.json lists it.

import QtQuick
import Quickshell
import Quickshell.Wayland
import qs
import qs.modules.dock

PanelWindow {
    id: root

    required property var modelData

    screen: root.modelData
    anchors.bottom: true
    anchors.left: true
    implicitWidth: 400
    implicitHeight: 60
    color: "#00ffff"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom

    Text {
        text: `PROBE DOCK ${DockState.items.length}`
        color: "#ff00ff"
        font.family: Theme.fontFamily
        font.pixelSize: 24
    }

    Component.onCompleted: console.log("theme-probe drew dock/Dock.qml")
}
