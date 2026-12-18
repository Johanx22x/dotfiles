pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import qs.modules
import QtQuick
import qs
import qs.components as Core
import qs.modules.cheatsheet
import qs.themes.mac
import "../components"

// Every described key binding, in columns, on one sheet under the menu bar.
PanelWindow {
    id: root

    required property var modelData
    readonly property int screenWidth: root.modelData?.width ?? 0
    readonly property int screenHeight: root.modelData?.height ?? 0

    readonly property int columnGap: 34
    readonly property int rowHeight: Mac.px(30)
    readonly property int headingHeight: Mac.px(18) + 18
    readonly property int columnCount: Math.max(1, Math.min(3,
        Math.floor((sheet.inner + root.columnGap) / (Mac.px(250) + root.columnGap))))
    readonly property int columnWidth:
        Math.floor((sheet.inner - root.columnGap * (root.columnCount - 1)) / root.columnCount)

    function heightOf(group: var): int {
        return root.headingHeight + group.binds.length * root.rowHeight;
    }

    // The groups in their order, cut into columns whose tallest is as short as
    // it can be. That height is always the sum of a run of groups, so the
    // smallest run that still fits is the answer.
    readonly property var columns: {
        const groups = Keybinds.groups;
        const heights = groups.map(root.heightOf);
        const fill = limit => {
            const out = [[]];
            let used = 0;
            groups.forEach((group, i) => {
                if (used > 0 && used + heights[i] > limit) {
                    out.push([]);
                    used = 0;
                }
                out[out.length - 1].push(group);
                used += heights[i];
            });
            return out;
        };
        const runs = [];
        for (let i = 0; i < heights.length; i++)
            for (let j = i, sum = 0; j < heights.length; j++)
                runs.push(sum += heights[j]);
        runs.sort((a, b) => a - b);
        const tallest = Math.max(0, ...heights);
        for (const limit of runs) {
            const out = limit >= tallest ? fill(limit) : [];
            if (out.length > 0 && out.length <= root.columnCount)
                return out;
        }
        return [];
    }

    screen: modelData
    visible: CheatsheetState.isOpen
    WlrLayershell.namespace: "quickshell-cheatsheet"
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
        if (!root.visible)
            return;
        list.contentY = 0;
        ground.forceActiveFocus();
        appear.restart();
    }

    NumberAnimation {
        id: appear

        target: sheet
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
        onClicked: CheatsheetState.close()

        function scroll(delta: int): void {
            const most = Math.max(0, list.contentHeight - list.height);
            list.contentY = Math.max(0, Math.min(most, list.contentY + delta));
        }

        Keys.onEscapePressed: CheatsheetState.close()
        Keys.onUpPressed: ground.scroll(-root.rowHeight * 2)
        Keys.onDownPressed: ground.scroll(root.rowHeight * 2)
        Keys.onPressed: event => {
            if (event.key !== Qt.Key_Slash && event.key !== Qt.Key_Question)
                return;
            CheatsheetState.close();
            event.accepted = true;
        }

        Glass {
            id: sheet

            readonly property int inner: Math.max(0, width - 52)
            readonly property int bodyHeight: list.visible ? list.contentHeight : sorry.height

            width: Math.min(980, root.screenWidth - 24)
            height: Math.min(22 + title.height + 8 + sheet.bodyHeight + 26, root.screenHeight - y - 20)
            x: Math.round((root.screenWidth - width) / 2)
            y: Theme.barHeight + 20
            radius: 26
            screen: root.modelData
            screenX: x
            screenY: y

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.AllButtons
            }

            Item {
                id: title

                x: 26
                y: 22
                width: sheet.inner
                height: 32

                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Keyboard shortcuts"
                    size: 18
                    font.weight: Font.DemiBold
                }

                RoundButton {
                    anchors.right: parent.right
                    symbol: "close"
                    symbolSize: 14
                    fill: Mac.film
                    onClicked: CheatsheetState.close()
                }
            }

            Core.ScrollList {
                id: list

                x: 26
                y: title.y + title.height + 8
                width: sheet.inner
                height: sheet.height - y - 26
                visible: Keybinds.available && root.columns.length > 0
                contentHeight: flow.implicitHeight
                showScrollBar: false

                Row {
                    id: flow

                    spacing: root.columnGap

                    Repeater {
                        model: root.columns

                        Column {
                            id: column

                            required property var modelData

                            width: root.columnWidth

                            Repeater {
                                model: column.modelData

                                KeyGroup {
                                    required property var modelData

                                    width: column.width
                                    group: modelData
                                    rowHeight: root.rowHeight
                                    headingHeight: root.headingHeight
                                }
                            }
                        }
                    }
                }
            }

            Core.ScrollBar {
                view: list
                x: sheet.width - 18
                y: list.y
                height: list.height
            }

            Label {
                id: sorry

                x: 26
                y: list.y
                width: sheet.inner
                visible: !list.visible
                wrapMode: Text.WordWrap
                color: Mac.dim
                text: Keybinds.available ? "No shortcut has a description."
                    : "This compositor does not say which keys are bound to what. The shortcuts still work: they are in its own configuration file."
            }
        }
    }
}
