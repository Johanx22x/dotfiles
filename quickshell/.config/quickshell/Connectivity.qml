// Whether there is a network and whether Bluetooth is on, for anything that shows it
// in one glyph. Choosing a network and pairing are the settings pages' business.

pragma Singleton

import Quickshell
import Quickshell.Bluetooth
import Quickshell.Networking
import QtQuick

Singleton {
    id: root

    // ---------------- Network ----------------

    readonly property var wifiDevice:
        Networking.devices.values.find(device => device.type === DeviceType.Wifi) ?? null
    readonly property var wifiNetwork:
        root.wifiDevice?.networks.values.find(network => network.connected) ?? null
    readonly property bool wired: Networking.devices.values.some(device =>
        device.type !== DeviceType.Wifi && device.connected)

    readonly property bool hasWifi: root.wifiDevice !== null
    readonly property bool wifiOn: root.hasWifi && Networking.wifiEnabled
    readonly property bool online: root.wired || root.wifiNetwork !== null

    // What to call it: the name of the wireless network, or which kind it is.
    readonly property string networkLabel: root.wired ? "Ethernet"
        : root.wifiNetwork?.name ?? "Wi-Fi"
    readonly property string networkGlyph: root.wired ? Icons.ethernet
        : root.wifiNetwork !== null ? Icons.wifi : Icons.wifiOff

    function toggleWifi(): void {
        if (root.hasWifi)
            Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // ---------------- Bluetooth ----------------

    // Null without a Bluetooth adapter.
    readonly property var adapter: Bluetooth.defaultAdapter

    readonly property bool hasBluetooth: root.adapter !== null
    readonly property bool bluetoothOn: root.adapter?.enabled ?? false

    function toggleBluetooth(): void {
        if (root.adapter)
            root.adapter.enabled = !root.adapter.enabled;
    }
}
