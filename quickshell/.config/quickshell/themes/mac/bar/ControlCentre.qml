pragma ComponentBehavior: Bound

import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import qs
import qs.modules
import qs.modules.clock
import qs.modules.notifications
import qs.modules.recorder
import qs.modules.settings
import qs.modules.shelf
import qs.themes.mac
import "../components"

// The control centre: the cover of what is playing, then the controls. A button
// with more behind it opens a page in the same panel, and the cover folds away
// to a strip so that the page is what one looks at.
ClippingRectangle {
    id: root

    readonly property string side: "right"
    readonly property string page: MacState.page
    readonly property bool playing: Track.active !== null && Track.title !== ""

    implicitWidth: 336
    implicitHeight: hero.height + body.implicitHeight + 36
    radius: 30
    color: "transparent"

    Behavior on implicitHeight {
        enabled: root.settled
        NumberAnimation { duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut }
    }
    property bool settled: false
    Component.onCompleted: Qt.callLater(() => root.settled = true)

    // ---------------- What is playing ------------------------------------

    Item {
        id: hero

        readonly property bool folded: root.page !== "main"

        width: parent.width
        height: !root.playing ? 0 : hero.folded ? 64 : 186
        clip: true

        Behavior on height {
            enabled: root.settled
            NumberAnimation { duration: 320; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut }
        }

        Cover {
            id: cover

            width: parent.width
            height: 186
            y: (parent.height - height) / 2
            visible: false
            layer.enabled: true
        }

        Rectangle {
            id: fade

            width: parent.width
            height: 186
            visible: false
            layer.enabled: true
            gradient: Gradient {
                GradientStop { position: 0.35; color: "#ffffffff" }
                GradientStop { position: 1; color: "#26ffffff" }
            }
        }

        MultiEffect {
            anchors.fill: cover
            source: cover
            maskEnabled: true
            maskSource: fade
            maskThresholdMin: 0.5
            maskSpreadAtMin: 1
            brightness: hero.folded ? -0.4 : -0.06
            Behavior on brightness { NumberAnimation { duration: 300 } }
        }

        // The title is white on a picture nobody chose for it.
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.3; color: "transparent" }
                GradientStop { position: 1; color: Qt.rgba(0, 0, 0, 0.5) }
            }
        }

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.leftMargin: 18
            anchors.rightMargin: 14
            anchors.bottomMargin: hero.folded ? 14 : 16
            spacing: 12

            Item {
                width: parent.width
                height: Math.max(names.height, keys.height)

                Column {
                    id: names

                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - keys.width - 12

                    Label {
                        width: parent.width
                        text: Track.title
                        size: hero.folded ? 14 : 17
                        font.weight: Font.Bold
                    }
                    Label {
                        width: parent.width
                        visible: text !== ""
                        text: Track.performer
                        size: 13
                        color: Qt.rgba(1, 1, 1, 0.75)
                    }
                }

                MusicKeys {
                    id: keys

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            SongLine {
                width: parent.width - 4
                visible: !hero.folded && (Track.active?.lengthSupported ?? false)
            }
        }
    }

    // ---------------- The page -------------------------------------------

    Loader {
        id: body

        x: 12
        y: hero.height + 18
        width: parent.width - 24
        sourceComponent: {
            switch (root.page) {
            case "wifi":      return wifi;
            case "bluetooth": return bluetooth;
            case "capture":   return capture;
            case "timer":     return timer;
            case "shelf":     return shelf;
            }
            return front;
        }
        onLoaded: if (root.settled)
            turn.restart()

        ParallelAnimation {
            id: turn

            NumberAnimation { target: body; property: "opacity"; from: 0; to: 1; duration: 220; easing.type: Easing.OutCubic }
            NumberAnimation { target: body; property: "x"; from: 22; to: 12; duration: 220; easing.type: Easing.OutCubic }
        }
    }

    component Tile: Item {
        id: tile

        property string symbol: ""
        property string text: ""
        property bool on: false
        property bool recording: false
        signal clicked

        width: (root.width - 24) / 4
        height: 76

        Rectangle {
            id: disc

            anchors.horizontalCenter: parent.horizontalCenter
            width: 50
            height: 50
            radius: 25
            color: tile.recording ? Mac.red : tile.on ? Theme.primary : pointer.containsMouse ? Mac.film3 : Mac.film2
            scale: pointer.pressed ? 0.92 : 1
            Behavior on color { ColorAnimation { duration: 200 } }
            Behavior on scale { NumberAnimation { duration: 120 } }

            Symbol {
                anchors.centerIn: parent
                name: tile.symbol
                size: 22
                color: tile.on && !tile.recording ? Theme.textOnPrimary : Mac.ink
            }
        }
        Label {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            width: parent.width - 4
            horizontalAlignment: Text.AlignHCenter
            text: tile.text
            size: 12.5
            color: Theme.textOnSurface
        }
        MouseArea {
            id: pointer

            anchors.fill: parent
            hoverEnabled: true
            onClicked: tile.clicked()
        }
    }

    component Header: Item {
        id: header

        property string title: ""
        default property alias trailing: slot.data

        width: parent?.width ?? 0
        height: 32

        RoundButton {
            id: backButton

            x: 6
            anchors.verticalCenter: parent.verticalCenter
            width: 30
            height: 30
            symbol: "back"
            symbolSize: 16
            fill: Mac.film2
            hoverFill: Mac.film3
            onClicked: MacState.page = "main"
        }
        Label {
            anchors.left: backButton.right
            anchors.leftMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            text: header.title
            size: 15
            font.weight: Font.DemiBold
        }
        Row {
            id: slot

            anchors.right: parent.right
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    component Line: Rectangle {
        id: line

        property string symbol: ""
        property string text: ""
        property string detail: ""
        property bool on: false
        default property alias trailing: end.data
        signal clicked

        width: parent?.width ?? 0
        height: line.detail !== "" ? 50 : 46
        radius: 14
        color: line.on ? Mac.film2 : pointer.containsMouse ? Mac.film : "transparent"

        Symbol {
            id: mark

            x: 10
            anchors.verticalCenter: parent.verticalCenter
            name: line.symbol
            size: 20
        }
        Column {
            anchors.left: mark.right
            anchors.leftMargin: 12
            anchors.right: end.left
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter

            Label { width: parent.width; text: line.text }
            Label { width: parent.width; visible: line.detail !== ""; text: line.detail; size: 12.5; color: Mac.dim; font.weight: Font.Normal }
        }
        MouseArea {
            id: pointer

            anchors.fill: parent
            hoverEnabled: true
            onClicked: line.clicked()
        }
        Row {
            id: end

            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    component SwitchLine: Line {
        id: switchLine

        property bool checked: false

        Switch { checked: switchLine.checked }
    }

    component HeaderSwitch: Switch {
        id: headerSwitch

        signal clicked

        MouseArea {
            anchors.fill: parent
            anchors.margins: -4
            onClicked: headerSwitch.clicked()
        }
    }

    component Note: Label {
        width: parent?.width ?? 0
        topPadding: 10
        bottomPadding: 10
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        size: 13
        color: Mac.dim
        font.weight: Font.Normal
    }

    Component {
        id: front

        Column {
            spacing: 18

            Row {
                Tile {
                    symbol: Connectivity.hasWifi ? Connectivity.wifiOn ? "wifi" : "wifiOff" : "wired"
                    text: Connectivity.hasWifi ? "Wi-Fi" : "Network"
                    on: Connectivity.hasWifi ? Connectivity.wifiOn : Connectivity.wired
                    onClicked: {
                        if (Connectivity.hasWifi)
                            MacState.page = "wifi";
                        else
                            SettingsState.openPage("network");
                    }
                }
                Tile {
                    symbol: "bluetooth"
                    text: "Bluetooth"
                    on: Connectivity.bluetoothOn
                    enabled: Connectivity.hasBluetooth
                    opacity: enabled ? 1 : 0.4
                    onClicked: MacState.page = "bluetooth"
                }
                Tile {
                    symbol: "moon"
                    text: "Silence"
                    on: NotificationState.dnd
                    onClicked: NotificationState.toggle()
                }
                Tile {
                    symbol: "sun"
                    text: "Night"
                    on: NightLight.enabled
                    onClicked: NightLight.toggle()
                }
            }

            ClippingRectangle {
                id: volume

                x: 6
                width: parent.width - 12
                height: 46
                radius: 23
                color: Mac.film2

                readonly property real level: Volume.muted ? 0 : Math.min(1, Volume.volume)
                readonly property real edge: volume.width * volume.level

                Rectangle {
                    width: volume.edge
                    height: parent.height
                    color: Mac.ink

                    Behavior on width {
                        enabled: !volumePointer.pressed
                        NumberAnimation { duration: 120 }
                    }
                }
                Symbol {
                    x: 14
                    anchors.verticalCenter: parent.verticalCenter
                    name: Volume.muted ? "muted" : "volume"
                    size: 20
                    color: volume.edge > 30 ? "#111111" : Mac.ink
                }
                Label {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    height: parent.height
                    width: Math.min(implicitWidth, 190)
                    text: Volume.sink?.description ?? Volume.sink?.name ?? "No output"
                    size: 13
                    color: volume.edge > volume.width - 16 - width / 2 ? "#111111" : Mac.ink
                }
                MouseArea {
                    id: volumePointer

                    function follow(x: real): void {
                        Volume.unmute();
                        Volume.setVolume(Math.max(0, Math.min(1, x / width)));
                    }

                    anchors.fill: parent
                    preventStealing: true
                    onPressed: mouse => {
                        if (mouse.x > 44)
                            follow(mouse.x);
                    }
                    onPositionChanged: mouse => follow(mouse.x)
                    onClicked: mouse => {
                        if (mouse.x <= 44)
                            Volume.toggleMuted();
                    }
                }
                WheelHandler {
                    acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
                    onWheel: event => event.angleDelta.y > 0 ? Volume.up() : Volume.down()
                }
            }

            Row {
                Tile {
                    symbol: "display"
                    text: RecorderState.recording ? "Stop" : "Capture"
                    recording: RecorderState.recording
                    onClicked: {
                        if (RecorderState.recording)
                            RecorderState.stop();
                        else
                            MacState.page = "capture";
                    }
                }
                Tile {
                    symbol: "replay"
                    text: `Last ${ReplayState.seconds} s`
                    onClicked: {
                        Panels.close();
                        MacState.saveReplay();
                    }
                }
                Tile {
                    symbol: "timer"
                    text: Countdown.active ? Countdown.text : "Timer"
                    on: Countdown.active
                    onClicked: MacState.page = "timer"
                }
                Tile {
                    symbol: "shelf"
                    text: "Shelf"
                    onClicked: MacState.page = "shelf"
                }
            }
        }
    }

    Component {
        id: wifi

        Column {
            spacing: 12

            // Scans while this page is what is on screen, and not a second more.
            Binding {
                target: Connectivity.wifiDevice
                property: "scannerEnabled"
                value: true
                when: Connectivity.wifiOn
                restoreMode: Binding.RestoreBindingOrValue
            }

            Header {
                title: "Wi-Fi"
                HeaderSwitch { checked: Connectivity.wifiOn; onClicked: Connectivity.toggleWifi() }
            }

            Column {
                width: parent.width
                spacing: 2
                visible: Connectivity.wifiOn

                Repeater {
                    model: [...(Connectivity.wifiDevice?.networks?.values ?? [])]
                        .filter(network => network.name)
                        .sort((a, b) => (b.connected - a.connected) || (b.known - a.known) || (b.signalStrength - a.signalStrength))
                        .slice(0, 6)

                    Line {
                        id: network

                        required property var modelData
                        readonly property bool open: network.modelData.security === WifiSecurityType.Open

                        symbol: "wifi"
                        text: network.modelData.name
                        detail: network.modelData.connected ? "Connected" : network.modelData.known ? "Saved"
                            : network.open ? "Open" : "Needs a password"
                        on: network.modelData.connected
                        onClicked: {
                            if (network.modelData.connected)
                                return;
                            // Typing a password needs the keyboard, which this
                            // panel never takes. The settings window has it.
                            if (network.modelData.known || network.open)
                                network.modelData.connect();
                            else
                                SettingsState.openPage("network");
                        }
                    }
                }
            }

            Note { visible: !Connectivity.wifiOn; text: "Wi-Fi is off" }
            PillButton {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Network settings"
                onClicked: SettingsState.openPage("network")
            }
        }
    }

    Component {
        id: bluetooth

        Column {
            spacing: 12

            Header {
                title: "Bluetooth"
                HeaderSwitch { checked: Connectivity.bluetoothOn; onClicked: Connectivity.toggleBluetooth() }
            }

            Column {
                id: devices

                readonly property var list: [...(Bluetooth.devices.values ?? [])].filter(device => device.paired || device.bonded)
                    .sort((a, b) => b.connected - a.connected).slice(0, 6)

                width: parent.width
                spacing: 2
                visible: Connectivity.bluetoothOn && devices.list.length > 0

                Repeater {
                    model: devices.list

                    Line {
                        id: device

                        required property var modelData
                        readonly property string kind: device.modelData.icon ?? ""

                        symbol: device.kind.startsWith("audio") ? "headset" : device.kind === "input-gaming" ? "gamepad"
                            : device.kind === "input-mouse" ? "mouse" : device.kind === "input-keyboard" ? "keyboard" : "bluetooth"
                        text: device.modelData.name || device.modelData.address
                        detail: device.modelData.state === BluetoothDeviceState.Connecting ? "Connecting"
                            : device.modelData.connected ? "Connected" : "Not connected"
                        on: device.modelData.connected
                        onClicked: {
                            if (device.modelData.connected)
                                device.modelData.disconnect();
                            else
                                device.modelData.connect();
                        }

                        Label {
                            visible: device.modelData.connected && device.modelData.batteryAvailable
                            text: `${Math.round((device.modelData.battery ?? 0) * 100)}%`
                            size: 13
                            color: Mac.dim
                        }
                    }
                }
            }

            Note {
                visible: !devices.visible
                text: Connectivity.bluetoothOn ? "Nothing is paired yet" : "Bluetooth is off"
            }
            PillButton {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Bluetooth settings"
                onClicked: SettingsState.openPage("bluetooth")
            }
        }
    }

    Component {
        id: capture

        Column {
            spacing: 18

            Header { title: "Capture" }

            Row {
                Tile { symbol: "display"; text: "Display"; on: MacState.target === "display"; onClicked: MacState.target = "display" }
                Tile { symbol: "window"; text: "Window"; on: MacState.target === "window"; onClicked: MacState.target = "window" }
                Tile { symbol: "region"; text: "Region"; on: MacState.target === "region"; onClicked: MacState.target = "region" }
                Tile {
                    symbol: "replay"
                    text: `Last ${ReplayState.seconds} s`
                    onClicked: {
                        Panels.close();
                        MacState.saveReplay();
                    }
                }
            }

            Column {
                width: parent.width
                spacing: 2

                SwitchLine {
                    symbol: "replay"
                    text: `Keep the last ${ReplayState.seconds} seconds`
                    checked: ReplayState.wanted
                    onClicked: ReplayState.setEnabled(!ReplayState.wanted)
                }
                SwitchLine {
                    symbol: "microphone"
                    text: "With the microphone in them"
                    checked: Config.recordingMicrophone
                    onClicked: {
                        Config.recordingMicrophone = !Config.recordingMicrophone;
                        ReplayState.reapply();
                    }
                }
                SwitchLine {
                    symbol: "timer"
                    text: "Wait 3 seconds first"
                    checked: MacState.waits
                    onClicked: MacState.waits = !MacState.waits
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                PillButton { text: "Screenshot"; radius: 17; onClicked: MacState.screenshot() }
                PillButton {
                    text: RecorderState.recording ? "Stop" : "Record"
                    radius: 17
                    primary: true
                    danger: RecorderState.recording
                    onClicked: {
                        if (RecorderState.recording)
                            RecorderState.stop();
                        else
                            MacState.record(MacState.target);
                    }
                }
            }
        }
    }

    Component {
        id: timer

        Column {
            spacing: 18

            Header { title: "Timer" }

            Ring {
                anchors.horizontalCenter: parent.horizontalCenter
                width: 150
                thickness: 12
                value: Countdown.fraction
                color: Mac.amber

                Label {
                    anchors.centerIn: parent
                    text: Countdown.text
                    size: 32
                    font.weight: Font.DemiBold
                    font.features: ({ tnum: 1 })
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                Repeater {
                    model: [5, 15, 25, 50]

                    PillButton {
                        required property int modelData

                        text: `${modelData} min`
                        size: 13
                        implicitWidth: 68
                        radius: 17
                        primary: Countdown.total === modelData * 60
                        onClicked: Countdown.set(modelData)
                    }
                }
            }

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8

                PillButton {
                    text: Countdown.running ? "Pause" : Countdown.active ? "Resume" : "Start"
                    radius: 17
                    onClicked: Countdown.toggle()
                }
                PillButton { visible: Countdown.active; text: "Cancel"; radius: 17; onClicked: Countdown.cancel() }
            }
        }
    }

    Component {
        id: shelf

        Column {
            spacing: 16

            Header {
                title: "Shelf"
                PillButton { visible: ShelfState.count > 0; text: "Clear"; size: 13; implicitHeight: 28; onClicked: ShelfState.clear() }
            }

            ShelfGrid {
                x: 6
                width: parent.width - 12
            }
        }
    }
}
