pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import qs.modules
import QtQuick
import qs.modules.powermenu
import qs.themes.mac
import "../components"

// The question, and one button for each answer.
PanelWindow {
    id: root

    required property var modelData
    readonly property int screenWidth: root.modelData?.width ?? 0
    readonly property int screenHeight: root.modelData?.height ?? 0

    // The core lists the mildest first and this dialog asks about shutting
    // down, so the order is turned round. Cancel is the dialog's own.
    readonly property var answers: PowerMenuState.actions.map((action, at) => ({
        at: at,
        id: action.id,
        label: action.label
    })).reverse().concat([{ at: -1, id: "cancel", label: "Cancel" }])

    property bool onCancel: false
    readonly property int chosen: root.onCancel ? root.answers.length - 1
        : PowerMenuState.selected < 0 ? -1
        : root.answers.findIndex(answer => answer.at === PowerMenuState.selected)

    function choose(index: int): void {
        root.onCancel = root.answers[index].id === "cancel";
        PowerMenuState.selected = root.answers[index].at;
    }

    function step(delta: int): void {
        const count = root.answers.length;
        root.choose(root.chosen < 0 ? (delta > 0 ? 0 : count - 1) : (root.chosen + delta + count) % count);
    }

    function activate(): void {
        if (root.onCancel)
            PowerMenuState.close();
        else
            PowerMenuState.activate();
    }

    screen: modelData
    visible: PowerMenuState.isOpen
    WlrLayershell.namespace: "quickshell-powermenu"
    // The panes in this window that want the compositor's blur: modules/BlurRegions.qml.
    BackgroundEffect.blurRegion: Region { regions: BlurRegions.of(root, BlurRegions.revision) }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors {
        top: true
        left: true
    }
    implicitWidth: root.screenWidth
    implicitHeight: root.screenHeight

    onVisibleChanged: {
        root.onCancel = false;
        if (!root.visible)
            return;
        ground.forceActiveFocus();
        appear.restart();
    }

    NumberAnimation {
        id: appear

        target: pane
        property: "opacity"
        from: 0
        to: 1
        duration: 140
    }

    MouseArea {
        id: ground

        width: root.screenWidth
        height: root.screenHeight
        acceptedButtons: Qt.AllButtons
        focus: true
        onClicked: PowerMenuState.close()

        Keys.onEscapePressed: PowerMenuState.close()
        Keys.onUpPressed: root.step(-1)
        Keys.onDownPressed: root.step(1)
        Keys.onTabPressed: root.step(1)
        Keys.onBacktabPressed: root.step(-1)
        Keys.onReturnPressed: root.activate()
        Keys.onEnterPressed: root.activate()

        Glass {
            id: pane

            width: 280
            height: question.implicitHeight + 40
            x: Math.round((root.screenWidth - width) / 2)
            y: Math.round((root.screenHeight - height) / 2)
            radius: 20
            screen: root.modelData
            screenX: x
            screenY: y

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Column {
                id: question

                x: 18
                y: 22
                width: parent.width - 36
                spacing: 8

                Symbol {
                    anchors.horizontalCenter: parent.horizontalCenter
                    name: "power"
                    size: 44
                }

                Label {
                    width: parent.width
                    topPadding: 4
                    horizontalAlignment: Text.AlignHCenter
                    text: "Shut down this computer?"
                    size: 16
                    font.weight: Font.DemiBold
                }

                Label {
                    width: parent.width
                    bottomPadding: 8
                    horizontalAlignment: Text.AlignHCenter
                    text: "Open apps will be closed."
                    size: 13
                    color: Mac.dim
                }

                Repeater {
                    model: root.answers

                    PillButton {
                        id: answer

                        required property int index
                        required property var modelData

                        width: question.width
                        text: answer.modelData.label
                        primary: answer.modelData.id === "poweroff"
                        onClicked: {
                            if (answer.modelData.id === "cancel")
                                PowerMenuState.close();
                            else
                                PowerMenuState.run(answer.modelData.id);
                        }

                        // Outside the button, so that it reads on the accent too.
                        Rectangle {
                            anchors.fill: parent
                            anchors.margins: -3
                            visible: root.chosen === answer.index
                            radius: answer.radius + 3
                            color: "transparent"
                            border.width: 2
                            border.color: Mac.ink
                        }

                        HoverHandler {
                            onHoveredChanged: if (hovered)
                                root.choose(answer.index)
                        }
                    }
                }
            }
        }
    }
}
