// The machine's own battery, for the machines that have one.
//
// NOT THE SAME WIDGET AS PeripheralBattery, and the split is the whole design.
// That one shows everything with a battery that is NOT powering the computer
// -- a mouse, a headset, a controller -- and filters this out by name. This
// one is the opposite filter, and the two never show the same device twice.
//
// It is worth being two widgets rather than one with a flag: a peripheral
// running flat means "go and charge that thing", while the machine running
// flat means "save your work". They deserve different thresholds and
// different words, and they do not belong side by side in one list.
//
// OFF UNLESS THIS MACHINE SAID IT IS A LAPTOP. See Config.laptopBattery --
// install.sh asks once, `laptop-modules` records the answer and the Bar page
// can change it afterwards, because a tracked configuration cannot know
// which of two machines it landed on.
//
// AND OFF ANYWAY WHEN THERE IS NO BATTERY. The flag is the intention; this is
// the check that the intention is possible. A desktop where somebody answered
// yes by mistake shows nothing rather than a permanent 0%.

import QtQuick
import qs
import qs.modules.bar

Rectangle {
    id: root

    readonly property var battery: Batteries.system
    readonly property bool alerting: root.battery?.level === "critical"

    readonly property color tint: {
        switch (root.battery?.level) {
        case "charging": return Theme.primary;
        case "critical": return Theme.critical;
        case "low":      return Theme.warning;
        default:         return Theme.textOnSurface;
        }
    }

    visible: root.battery !== null

    implicitWidth: reading.implicitWidth + 12
    implicitHeight: Theme.groupHeight - 8
    radius: height / 2

    // The same tinted pill the peripheral widget uses when something is nearly
    // flat, at the same alpha and for the same reason: on a bar where
    // everything is a translucent pill over glass, a solid block of colour
    // reads as an error dialog that got loose.
    color: root.alerting ? Qt.alpha(Theme.critical, 0.18) : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    Row {
        id: reading

        anchors.centerIn: parent
        spacing: 5

        Text {
            anchors.verticalCenter: parent.verticalCenter

            text: root.battery?.glyph ?? ""
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: root.tint

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter

            text: `${root.battery?.charge ?? 0}%`
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: root.tint

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }
        }
    }

}
