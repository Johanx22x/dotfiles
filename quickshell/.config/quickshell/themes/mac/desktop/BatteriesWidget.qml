pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.bar
import qs.themes.mac
import "../components"

// The charge of everything with a battery. The medium one always has three places,
// on the same grid as the system widget and filled from the left: an empty ring
// says there is room, and one device alone in the middle looked like a widget that
// had failed to load the rest.
Widget {
    id: root

    readonly property int slots: root.size === "S" ? 1 : 3

    readonly property var entries: [Batteries.system, ...Batteries.entries].filter(entry => entry && entry.charge >= 0)
        .slice(0, root.slots)

    Row {
        id: row

        anchors.centerIn: parent
        width: parent.width

        Repeater {
            model: root.slots

            Column {
                id: battery

                required property int index
                readonly property var entry: root.entries[battery.index] ?? null

                width: row.width / root.slots
                spacing: 8

                Ring {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: root.size === "S" ? 70 : 60
                    opacity: battery.entry ? 1 : 0.6
                    value: (battery.entry?.charge ?? 0) / 100
                    color: Mac.batteryColor(battery.entry)

                    Symbol {
                        anchors.centerIn: parent
                        visible: battery.entry !== null
                        name: Mac.deviceSymbol(battery.entry?.glyph ?? "")
                        size: parent.width * 0.38
                    }
                }
                Label {
                    anchors.horizontalCenter: parent.horizontalCenter
                    // Keeps its height when empty, so the rings stay in line.
                    text: battery.entry ? `${battery.entry.charge}%` : " "
                    size: root.size === "S" ? 13 : 12
                    font.weight: Font.DemiBold
                    font.features: ({ tnum: 1 })
                }
            }
        }
    }
}
