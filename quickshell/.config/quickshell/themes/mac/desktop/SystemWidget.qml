pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.island
import "../components"

// The processor, or the three readings that say whether the machine is busy.
Widget {
    id: root

    // The sensors are read while something is looking at them.
    Binding {
        target: SystemStats
        property: "active"
        value: true
        when: root.visible
        restoreMode: Binding.RestoreBindingOrValue
    }

    component Reading: Column {
        id: reading

        property string name: ""
        property string detail: ""
        property real percent: 0
        property color color: Theme.primary
        property int side: 60

        spacing: 8

        Ring {
            anchors.horizontalCenter: parent.horizontalCenter
            width: reading.side
            value: reading.percent / 100
            color: reading.color

            Label {
                anchors.centerIn: parent
                text: Math.round(reading.percent)
                size: 15
                font.weight: Font.DemiBold
                font.features: ({ tnum: 1 })
            }
        }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 5

            Label { text: reading.name; size: 12; font.weight: Font.DemiBold }
            Label { text: reading.detail; size: 12; color: Qt.rgba(1, 1, 1, 0.66) }
        }
    }

    Item {
        anchors.fill: parent
        visible: root.size === "S"

        Label { text: "CPU"; size: 13; font.weight: Font.DemiBold; color: Qt.rgba(1, 1, 1, 0.66) }
        Label { anchors.right: parent.right; text: `${Math.round(SystemStats.cpuTemp)}°`; size: 13; color: Qt.rgba(1, 1, 1, 0.66) }
        Ring {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: 74
            value: SystemStats.cpuPercent / 100

            Label {
                anchors.centerIn: parent
                text: Math.round(SystemStats.cpuPercent)
                size: 18
                font.weight: Font.DemiBold
                font.features: ({ tnum: 1 })
            }
        }
    }

    Row {
        id: three

        anchors.verticalCenter: parent.verticalCenter
        visible: root.size !== "S"
        width: parent.width

        readonly property real share: width / (SystemStats.gpuAvailable ? 3 : 2)

        Reading { width: three.share; name: "CPU"; detail: `${Math.round(SystemStats.cpuTemp)}°`; percent: SystemStats.cpuPercent }
        Reading {
            width: three.share
            visible: SystemStats.gpuAvailable
            name: "GPU"
            detail: `${Math.round(SystemStats.gpuTemp)}°`
            percent: SystemStats.gpuPercent
            color: Theme.tertiary
        }
        Reading {
            width: three.share
            name: "RAM"
            detail: `${Math.round(SystemStats.ramUsed)} GB`
            percent: SystemStats.ramPercent
            color: Theme.secondary
        }
    }
}
