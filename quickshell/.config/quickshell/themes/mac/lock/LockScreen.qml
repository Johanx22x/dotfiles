pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules
import qs.modules.clock
import qs.modules.lock
import qs.modules.notifications
import qs.modules.powermenu
import qs.modules.wallpaper
import qs.themes.mac
import "../components"

// The lock screen: the hour in white over the minutes in the accent, and the
// field beside the language and the power. No bar, no dock, no notch.
//
// IT SHOWS DOTS AND NOT LETTERS because dots are all it is given. The keys, the
// password and the check are the core's, and nothing here could open the lock.
Item {
    id: root

    required property var modelData

    readonly property bool narrow: root.width < 900
    readonly property bool typing: LockState.length > 0 || LockState.checking
    readonly property bool refused: LockState.problem !== ""
    // PAM says this one itself, and it is the only message longer than a field.
    readonly property bool waiting: LockState.problem.length > 24

    readonly property color pill: Qt.rgba(0, 0, 0, 0.42)
    readonly property color pillHover: Qt.rgba(0, 0, 0, 0.6)

    // Each monitor locks over its own wallpaper.
    readonly property string path: WallpaperLibrary.pathFor(root.modelData?.name ?? "")

    Image {
        id: picture

        anchors.fill: parent
        source: root.path === "" ? ""
            : Config.isWallpaperVideo(root.path) ? Config.wallpaperThumbUrl(root.path) : Config.wallpaperFullUrl(root.path)
        sourceSize: Qt.size(Math.ceil(root.width), Math.ceil(root.height))
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Frost {
        anchors.fill: parent
        screenName: root.modelData?.name ?? ""
        strength: 1
        opacity: root.typing ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 500; easing.type: Easing.InOutQuad } }

        Rectangle {
            anchors.fill: parent
            color: Qt.rgba(0, 0, 0, 0.38)
        }
    }

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.6) }
            GradientStop { position: 0.6; color: "transparent" }
        }
    }

    // ---------------- The clock ------------------------------------------

    readonly property int digitSize: Math.max(1, Math.round(Math.min(root.height, root.width) * 0.34))

    // The line is shorter than the font asks for, and Text does not honour that for
    // a single line: the box is ours and the digits sit in the middle of it.
    component Digits: Item {
        property alias text: digits.text
        property alias color: digits.color

        width: digits.implicitWidth
        height: root.digitSize * 0.83

        Text {
            id: digits

            anchors.verticalCenter: parent.verticalCenter
            font.family: Theme.fontFamily
            font.pixelSize: root.digitSize
            font.weight: Font.Bold
            font.letterSpacing: -root.digitSize * 0.035
            // The default draws from a distance field made for small text, and at
            // this size the curves come out as straight pieces.
            renderType: Text.NativeRendering
        }
    }

    Column {
        x: root.width * 0.05
        y: root.height * 0.09

        Digits {
            x: -root.digitSize * 0.06
            text: Config.use24Hour ? Qt.formatTime(Time.now, "HH") : Qt.formatTime(Time.now, "hh AP").slice(0, 2)
            color: Mac.ink
        }
        Digits {
            x: -root.digitSize * 0.06
            text: Qt.formatTime(Time.now, "mm")
            color: Theme.primary
        }
        Label {
            topPadding: root.height * 0.035
            text: Qt.formatDate(Time.now, "dddd d MMMM")
            size: Math.min(root.width, root.height * 1.5) * 0.016 + 6
            font.weight: Font.DemiBold
        }
    }

    // ---------------- What is going on -----------------------------------

    Column {
        id: news

        x: root.width * 0.05
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.07
        spacing: 12

        Rectangle {
            id: waitingNotes

            readonly property int count: NotificationState.history.length

            visible: Themes.option("lockCount") && count > 0
            width: newsRow.implicitWidth + 28
            height: 36
            radius: 18
            color: root.pill

            Row {
                id: newsRow

                anchors.centerIn: parent
                spacing: 9

                Symbol { anchors.verticalCenter: parent.verticalCenter; name: "bell"; size: 17 }
                Label {
                    text: waitingNotes.count === 1 ? "1 notification" : `${waitingNotes.count} notifications`
                    size: 13.5
                }
            }
        }

        Rectangle {
            id: song

            visible: Themes.option("lockSong") && Track.active !== null && Track.title !== ""
            width: 340
            height: 72
            radius: 20
            color: root.pill

            Cover {
                id: cover

                x: 10
                anchors.verticalCenter: parent.verticalCenter
                width: 52
                height: 52
                radius: 12
            }
            Column {
                anchors.left: cover.right
                anchors.leftMargin: 12
                anchors.right: keys.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                Label { width: parent.width; text: Track.title; font.weight: Font.DemiBold }
                Label { width: parent.width; visible: text !== ""; text: Track.performer; size: 13; color: Qt.rgba(1, 1, 1, 0.7) }
            }
            MusicKeys {
                id: keys

                anchors.right: parent.right
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }

    // ---------------- The field ------------------------------------------

    Column {
        anchors.right: parent.right
        anchors.rightMargin: root.width * 0.05
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.07 + (root.narrow && news.height > 0 ? news.height + 24 : 0)
        spacing: 10

        Label {
            leftPadding: 17
            width: row.width
            height: 20
            size: 13
            color: Qt.rgba(1, 1, 1, 0.82)
            text: root.waiting ? LockState.problem : LockState.capsLock ? "Caps Lock is on" : ""
        }

        Row {
            id: row

            spacing: 12

            Rectangle {
                id: field

                width: 260
                height: 42
                radius: 21
                // Dark and not white: a pale wallpaper swallowed the words.
                color: root.pill
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.17)

                transform: Translate { id: shaken }

                SequentialAnimation {
                    id: shake

                    NumberAnimation { target: shaken; property: "x"; to: -11; duration: 84 }
                    NumberAnimation { target: shaken; property: "x"; to: 10; duration: 84 }
                    NumberAnimation { target: shaken; property: "x"; to: -7; duration: 84 }
                    NumberAnimation { target: shaken; property: "x"; to: 4; duration: 84 }
                    NumberAnimation { target: shaken; property: "x"; to: 0; duration: 84 }
                }

                Connections {
                    target: LockState

                    function onRefusalsChanged(): void {
                        shake.restart();
                    }
                }

                Row {
                    x: 18
                    anchors.verticalCenter: parent.verticalCenter
                    visible: LockState.length > 0
                    spacing: 6

                    Repeater {
                        model: Math.min(LockState.length, 14)

                        Rectangle {
                            width: 8
                            height: 8
                            radius: 4
                            color: Mac.ink
                        }
                    }
                }
                Label {
                    x: 17
                    height: parent.height
                    visible: LockState.length === 0
                    text: LockState.checking ? "Checking" : root.waiting ? "Locked for now"
                        : root.refused ? LockState.problem : "Enter password"
                    color: root.refused && !root.waiting ? "#ffb3ae" : Qt.rgba(1, 1, 1, 0.75)
                    font.weight: Font.Normal
                }
                RoundButton {
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    width: 30
                    height: 30
                    symbol: "go"
                    symbolSize: 16
                    fill: Qt.rgba(1, 1, 1, 0.19)
                    hoverFill: Qt.rgba(1, 1, 1, 0.36)
                    onClicked: LockState.submit()
                }
            }

            Rectangle {
                width: 42
                height: 42
                radius: 21
                color: language.containsMouse ? root.pillHover : root.pill
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, 0.17)

                Label {
                    anchors.centerIn: parent
                    text: Config.keyboardLayout.slice(0, 2).toUpperCase()
                    size: 13
                    font.weight: Font.DemiBold
                }
                MouseArea {
                    id: language

                    anchors.fill: parent
                    hoverEnabled: true
                    onClicked: Config.cycleKeyboardLayout()
                }
            }

            RoundButton {
                width: 42
                height: 42
                symbol: "power"
                symbolSize: 19
                fill: root.pill
                hoverFill: root.pillHover
                onClicked: power.visible = !power.visible
            }
        }
    }

    Rectangle {
        id: power

        visible: false
        anchors.right: parent.right
        anchors.rightMargin: root.width * 0.05
        anchors.bottom: parent.bottom
        anchors.bottomMargin: root.height * 0.07 + 54 + (root.narrow && news.height > 0 ? news.height + 24 : 0)
        width: choices.implicitWidth
        height: choices.implicitHeight
        radius: 12
        color: Theme.surfaceContainer
        border.width: 1
        border.color: Mac.edge

        MenuList {
            id: choices

            minWidth: 160
            onChosen: power.visible = false
            entries: [
                { text: "Restart", run: () => PowerMenuState.run("reboot") },
                { text: "Shut down", run: () => PowerMenuState.run("poweroff") }
            ]
        }
    }

    NumberAnimation on opacity { from: 0; to: 1; duration: 350 }
}
