pragma ComponentBehavior: Bound

import Quickshell.Bluetooth
import QtQuick
import QtQuick.Shapes
import qs
import qs.modules.clock
import qs.modules.island
import qs.modules.notifications
import qs.modules.osd
import qs.modules.recorder
import qs.themes.mac
import "../components"

// The notch. It reports and it never asks: nothing in it can be clicked, hovered
// or scrolled, and everything it shows is controlled from the panel on the right.
//
// ONE STATE AT A TIME, IN ORDER OF HOW SOON IT MATTERS: something that just
// happened, then the machine too hot, recording, sharing, the timer, the music.
// Music is the only one that shares, because it is the only one that can run for
// hours beside another.
Item {
    id: root

    property bool active: true

    readonly property bool music: Track.active !== null && Track.title !== "" && (Track.playing || lingering.running)

    // A paused song stays for a moment and then goes: a browser keeps its player
    // on the bus for as long as the tab is open.
    Timer {
        id: lingering

        interval: 30000
    }

    Connections {
        target: Track

        function onPlayingChanged(): void {
            if (Track.playing)
                lingering.stop();
            else
                lingering.restart();
        }

        function onTitleChanged(): void {
            if (Track.title !== "" && root.settled)
                songSettles.restart();
        }
    }

    // ---------------- What just happened ----------------------------------

    property var message: null
    property bool settled: false

    // Everything announces itself once while the shell starts.
    Timer {
        interval: 4000
        running: true
        onTriggered: root.settled = true
    }

    function flash(message: var, duration: int): void {
        if (!root.settled)
            return;
        root.message = message;
        messageEnds.interval = duration;
        messageEnds.restart();
    }

    function say(symbol: string, text: string): void {
        root.flash({ kind: "message", symbol: symbol, text: text }, 2000);
    }

    Timer {
        id: messageEnds

        onTriggered: root.message = null
    }

    // A player announces the title and the artist one after the other.
    Timer {
        id: songSettles

        interval: 250
        onTriggered: if (Track.playing)
            root.flash({ kind: "song" }, 2400)
    }

    Connections {
        target: MacState

        function onSaid(symbol: string, text: string): void {
            root.say(symbol, text);
        }
    }

    Connections {
        target: OsdState

        function onKindChanged(): void {
            if (OsdState.kind === "dnd")
                root.say(NotificationState.dnd ? "moon" : "bell", NotificationState.dnd ? "Silence is on" : "Silence is off");
            else if (OsdState.kind === "replay")
                root.say("replay", `Last ${ReplayState.seconds} seconds saved`);
        }
    }

    Connections {
        target: Microphone

        function onIsOpenChanged(): void {
            if (Microphone.ready && !Microphone.gated)
                root.say("microphone", Microphone.isOpen ? "Microphone on" : "Microphone muted");
        }
    }

    Connections {
        target: Config

        function onKeyboardLayoutChanged(): void {
            root.say("keyboard", Config.layoutName(Config.keyboardLayout) || Config.keyboardLayout.toUpperCase());
        }
    }

    Connections {
        target: RecorderState

        function onRecordingChanged(): void {
            if (!RecorderState.recording)
                root.say("check", "Recording stopped");
        }
    }

    Instantiator {
        model: Bluetooth.devices

        QtObject {
            id: watch

            required property var modelData
            readonly property bool connected: watch.modelData?.connected ?? false
            onConnectedChanged: if (watch.connected && (watch.modelData?.icon ?? "").startsWith("audio"))
                root.flash({ kind: "headset", device: watch.modelData }, 2400)
        }
    }

    // ---------------- Which state, and how big ----------------------------

    readonly property bool level: OsdState.kind === "volume" || OsdState.kind === "brightness"
    readonly property bool urgent: RecorderState.recording || MacState.sharing || Countdown.active

    readonly property string state_: {
        if (root.level)
            return "level";
        if (root.message)
            return root.message.kind;
        if (SystemStats.thermalAlert)
            return "hot";
        if (root.urgent)
            return root.music ? "two" : RecorderState.recording ? "recording" : MacState.sharing ? "sharing" : "timer";
        return root.music ? "music" : "rest";
    }

    readonly property var sizes: ({
        rest: [190, 34], music: [236, 34], recording: [250, 34], sharing: [270, 34], timer: [230, 34],
        two: [250, 34], level: [300, 34], headset: [330, 64], message: [270, 34], hot: [230, 34], song: [320, 76]
    })
    readonly property bool tall: root.sizes[root.state_][1] > 40

    width: Mac.barScale * Math.max(root.sizes[root.state_][0],
        root.state_ === "message" ? (content.item?.implicitWidth ?? 0) + 28 : 0)
    height: Mac.barScale * root.sizes[root.state_][1]

    Behavior on width {
        NumberAnimation { duration: 420; easing.type: Easing.Bezier; easing.bezierCurve: Mac.spring }
    }
    Behavior on height {
        NumberAnimation { duration: 420; easing.type: Easing.Bezier; easing.bezierCurve: Mac.spring }
    }

    // ---------------- The shape -------------------------------------------

    Shape {
        id: shape

        readonly property real flare: 10 * Mac.barScale
        property real round: (root.tall ? 26 : 16) * Mac.barScale
        readonly property real w: root.width
        readonly property real h: root.height

        Behavior on round { NumberAnimation { duration: 300 } }

        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer

        ShapePath {
            strokeWidth: -1
            fillColor: "#000000"
            startX: -shape.flare
            startY: 0

            PathLine { x: shape.w + shape.flare; y: 0 }
            PathArc { x: shape.w; y: shape.flare; radiusX: shape.flare; radiusY: shape.flare; direction: PathArc.Counterclockwise }
            PathLine { x: shape.w; y: shape.h - shape.round }
            PathArc { x: shape.w - shape.round; y: shape.h; radiusX: shape.round; radiusY: shape.round }
            PathLine { x: shape.round; y: shape.h }
            PathArc { x: 0; y: shape.h - shape.round; radiusX: shape.round; radiusY: shape.round }
            PathLine { x: 0; y: shape.flare }
            PathArc { x: -shape.flare; y: 0; radiusX: shape.flare; radiusY: shape.flare; direction: PathArc.Counterclockwise }
        }
    }

    // ---------------- What is in it ---------------------------------------

    // Drawn at the sizes above and grown as a whole.
    Item {
        id: stage

        width: root.width / Mac.barScale
        height: root.height / Mac.barScale
        scale: Mac.barScale
        transformOrigin: Item.TopLeft

        Loader {
            id: content

            anchors.fill: parent
            anchors.leftMargin: root.state_ === "song" ? 12 : 14
            anchors.rightMargin: root.state_ === "song" ? 18 : 14
            active: root.active
            clip: true

            sourceComponent: {
                switch (root.state_) {
                case "music":     return music;
                case "recording": return recording;
                case "sharing":   return sharing;
                case "timer":     return timer;
                case "two":       return two;
                case "level":     return level;
                case "headset":   return headset;
                case "message":   return message;
                case "hot":       return hot;
                case "song":      return song;
                }
                return null;
            }
            onLoaded: arrive.restart()

            ParallelAnimation {
                id: arrive

                NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: 300; easing.type: Easing.OutCubic }
                NumberAnimation { target: content; property: "scale"; from: 0.94; to: 1; duration: 300; easing.type: Easing.OutCubic }
            }
        }
    }

    component Ends: Item {
        id: ends

        property alias start: first.data
        property alias end: last.data

        Row {
            id: first

            anchors.left: parent.left
            height: parent.height
            spacing: 9
        }
        Row {
            id: last

            anchors.right: parent.right
            height: parent.height
            spacing: 9
        }
    }

    component Small: Label {
        size: 13.5
        height: parent?.height ?? 0
        font.features: ({ tnum: 1 })
    }

    component Mark: Symbol {
        anchors.verticalCenter: parent?.verticalCenter
        size: 17
    }

    component SmallCover: Cover {
        anchors.verticalCenter: parent?.verticalCenter
        width: 20
        height: 20
        radius: 5
    }

    component Bars: Equalizer {
        anchors.verticalCenter: parent?.verticalCenter
    }

    component RecordingDot: Rectangle {
        id: recordingDot

        anchors.verticalCenter: parent?.verticalCenter
        width: 9
        height: 9
        radius: 4.5
        color: Mac.red

        SequentialAnimation on opacity {
            running: recordingDot.visible
            loops: Animation.Infinite
            NumberAnimation { to: 0.35; duration: 1200; easing.type: Easing.InOutSine }
            NumberAnimation { to: 1; duration: 1200; easing.type: Easing.InOutSine }
        }
    }

    component TimeRing: Ring {
        anchors.verticalCenter: parent?.verticalCenter
        width: 20
        thickness: 3
        value: Countdown.fraction
        color: Mac.amber
    }

    Component {
        id: music

        Ends {
            start: SmallCover {}
            end: Bars {}
        }
    }

    Component {
        id: recording

        Ends {
            start: [
                RecordingDot {},
                Small { text: Mac.clock(MacState.recordingFor); color: "#ff6961" }
            ]
            end: Small { text: "Recording"; color: Mac.faint }
        }
    }

    Component {
        id: sharing

        Ends {
            start: Mark { name: "display"; color: Mac.green }
            end: Small { text: `${IslandState.captureOwner || "An app"} sees this screen`; width: Math.min(implicitWidth, 206) }
        }
    }

    Component {
        id: timer

        Ends {
            start: TimeRing {}
            end: Small { text: Countdown.text; color: Mac.amber }
        }
    }

    Component {
        id: two

        Ends {
            start: [SmallCover {}, Bars {}]
            end: [
                RecordingDot { visible: RecorderState.recording },
                Small { visible: RecorderState.recording; text: Mac.clock(MacState.recordingFor); color: "#ff6961" },
                Mark { visible: !RecorderState.recording && MacState.sharing; name: "display"; color: Mac.green },
                Small { visible: !RecorderState.recording && !MacState.sharing; text: Countdown.text; color: Mac.amber },
                TimeRing { visible: !RecorderState.recording && !MacState.sharing }
            ]
        }
    }

    Component {
        id: level

        Item {
            Symbol {
                id: levelSymbol

                anchors.verticalCenter: parent.verticalCenter
                name: OsdState.kind === "brightness" ? "sun" : OsdState.muted ? "muted" : "volume"
                size: 17
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: levelSymbol.right
                anchors.leftMargin: 12
                anchors.right: amount.left
                anchors.rightMargin: 8
                height: 5
                radius: 2.5
                color: Qt.rgba(1, 1, 1, 0.19)

                Rectangle {
                    width: parent.width * (OsdState.muted ? 0 : Math.min(1, OsdState.value / 100))
                    height: parent.height
                    radius: parent.radius
                    color: Mac.ink

                    Behavior on width { NumberAnimation { duration: 120 } }
                }
            }
            Small {
                id: amount

                anchors.right: parent.right
                width: 36
                horizontalAlignment: Text.AlignRight
                text: OsdState.muted ? "Mute" : OsdState.value
            }
        }
    }

    Component {
        id: headset

        Ends {
            readonly property var device: root.message?.device ?? null

            start: [
                Mark { name: "headset"; size: 28 },
                Column {
                    anchors.verticalCenter: parent?.verticalCenter
                    Label { text: root.message?.device?.name ?? "Headset"; size: 13.5; font.weight: Font.DemiBold; width: Math.min(implicitWidth, 170) }
                    Label { text: "Connected"; size: 13; color: Mac.faint }
                }
            ]
            end: [
                Small {
                    visible: root.message?.device?.batteryAvailable ?? false
                    text: `${Math.round((root.message?.device?.battery ?? 0) * 100)}%`
                    color: Mac.green
                },
                Ring {
                    anchors.verticalCenter: parent?.verticalCenter
                    visible: root.message?.device?.batteryAvailable ?? false
                    width: 20
                    thickness: 3
                    value: root.message?.device?.battery ?? 0
                    color: Mac.green
                }
            ]
        }
    }

    Component {
        id: message

        Item {
            implicitWidth: said.implicitWidth + 40

            Symbol {
                anchors.verticalCenter: parent.verticalCenter
                name: root.message?.symbol ?? ""
                size: 17
            }
            Small {
                id: said

                anchors.right: parent.right
                text: root.message?.text ?? ""
            }
        }
    }

    Component {
        id: hot

        Ends {
            start: Mark { name: "hot"; color: Mac.red }
            end: Small {
                text: `${SystemStats.thermalSource} ${Math.round(SystemStats.thermalTemp)}°`
                color: "#ff6961"
                font.weight: Font.DemiBold
            }
        }
    }

    Component {
        id: song

        Item {
            Cover {
                id: cover

                anchors.verticalCenter: parent.verticalCenter
                width: 52
                height: 52
                radius: 14

                NumberAnimation on scale {
                    from: 0.4
                    to: 1
                    duration: 500
                    easing.type: Easing.Bezier
                    easing.bezierCurve: [0.3, 1.5, 0.5, 1, 1, 1]
                }
            }
            Column {
                id: lines

                anchors.verticalCenter: parent.verticalCenter
                anchors.left: cover.right
                anchors.leftMargin: 12
                anchors.right: bars.left
                anchors.rightMargin: 12
                spacing: 2

                Label { width: parent.width; text: Track.title; size: 15; font.weight: Font.DemiBold }
                Label { width: parent.width; text: Track.performer; visible: text !== ""; size: 13; color: Mac.faint }

                ParallelAnimation {
                    running: true
                    NumberAnimation { target: rise; property: "y"; from: 10; to: 0; duration: 450; easing.type: Easing.OutCubic }
                    NumberAnimation { target: lines; property: "opacity"; from: 0; to: 1; duration: 450 }
                }
                transform: Translate { id: rise }
            }
            Equalizer {
                id: bars

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}
