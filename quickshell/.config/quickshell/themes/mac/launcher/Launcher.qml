pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import qs.modules
import QtQuick
import qs
import qs.components as Core
import qs.modules.launcher
import qs.themes.mac
import "../components"

// One pane in the upper half of the screen: a field and what it found.
PanelWindow {
    id: root

    required property var modelData
    readonly property int screenWidth: root.modelData?.width ?? 0
    readonly property int screenHeight: root.modelData?.height ?? 0

    readonly property bool picking: LauncherState.mode === "clipboard"
    readonly property int rowHeight: Mac.px(48)
    readonly property int rowsShown: Math.max(3, Math.min(8,
        Math.floor((root.screenHeight * 0.76 - searchRow.height - 16) / root.rowHeight)))

    screen: modelData
    visible: LauncherState.isOpen
    WlrLayershell.namespace: "quickshell-launcher"
    // The panes in this window that want the compositor's blur: modules/BlurRegions.qml.
    BackgroundEffect.blurRegion: Region { regions: BlurRegions.of(root, BlurRegions.revision) }
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    // The whole screen, so that a click outside the pane is ours to close on.
    anchors {
        top: true
        left: true
    }
    implicitWidth: root.screenWidth
    implicitHeight: root.screenHeight

    onVisibleChanged: {
        if (!root.visible)
            return;
        input.forceActiveFocus();
        appear.restart();
    }

    MouseArea {
        width: root.screenWidth
        height: root.screenHeight
        acceptedButtons: Qt.AllButtons
        onClicked: LauncherState.close()
    }

    NumberAnimation {
        id: appear

        target: pane
        property: "opacity"
        from: 0
        to: 1
        duration: 140
    }

    Glass {
        id: pane

        width: Math.min(620, root.screenWidth - 28)
        height: searchRow.height + 1 + (LauncherState.count > 0 ? list.height + 16 : nothing.height)
        x: Math.round((root.screenWidth - width) / 2)
        y: Math.round(root.screenHeight * 0.2)
        radius: 20
        screen: root.modelData
        screenX: x
        screenY: y

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Item {
            id: searchRow

            width: parent.width
            height: Math.max(24, input.implicitHeight) + 30

            Symbol {
                id: sign

                x: 20
                anchors.verticalCenter: parent.verticalCenter
                name: root.picking ? "clipboard" : "search"
                size: 24
            }

            TextInput {
                id: input

                anchors.left: sign.right
                anchors.leftMargin: 14
                anchors.right: parent.right
                anchors.rightMargin: 20
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                focus: true
                font.family: Theme.fontFamily
                font.pixelSize: Mac.px(21)
                color: Mac.ink
                selectionColor: Qt.alpha(Theme.primary, 0.45)
                selectedTextColor: Mac.ink

                text: LauncherState.query
                onTextEdited: LauncherState.query = text

                Keys.onEscapePressed: LauncherState.back()
                Keys.onReturnPressed: LauncherState.activate()
                Keys.onEnterPressed: LauncherState.activate()
                Keys.onUpPressed: LauncherState.step(-1)
                Keys.onDownPressed: LauncherState.step(1)

                // A lone ">" is already text, so its hint goes after it.
                Label {
                    x: input.text === "" ? 0 : input.contentWidth + 10
                    width: input.width - x
                    anchors.verticalCenter: parent.verticalCenter
                    visible: input.text === "" || input.text === ">"
                    text: input.text === ">" ? "Run a command"
                        : root.picking ? "Search the clipboard" : "Search apps"
                    size: 21
                    font.weight: Font.Normal
                    color: Mac.dim
                }
            }
        }

        Rectangle {
            y: searchRow.height
            width: parent.width
            height: 1
            color: Mac.edge
        }

        ListView {
            id: list

            x: 8
            y: searchRow.height + 9
            width: parent.width - 16
            height: Math.min(LauncherState.count, root.rowsShown) * root.rowHeight
            visible: LauncherState.count > 0
            clip: true
            interactive: contentHeight > height
            boundsBehavior: Flickable.StopAtBounds
            model: LauncherState.items
            currentIndex: LauncherState.selected
            highlightMoveDuration: 0
            preferredHighlightBegin: 0
            preferredHighlightEnd: height
            highlightRangeMode: ListView.ApplyRange

            delegate: HitRow {
                required property int index
                required property var modelData

                width: ListView.view.width
                height: root.rowHeight
                kind: LauncherState.mode
                entry: modelData
                current: index === LauncherState.selected
                onHovered: area => LauncherState.hover(area, index)
                onChosen: LauncherState.activateAt(index)
            }

            Core.ScrollBar {
                view: list
                anchors.right: parent.right
                anchors.rightMargin: -6
                anchors.top: parent.top
                anchors.bottom: parent.bottom
            }
        }

        Label {
            id: nothing

            x: 22
            y: searchRow.height + 1
            width: parent.width - 44
            height: Mac.px(50)
            visible: LauncherState.count === 0
            text: root.picking && ClipboardHistory.entries.length === 0
                ? "Nothing has been copied yet." : "Nothing matches that."
            color: Mac.dim
        }
    }
}
