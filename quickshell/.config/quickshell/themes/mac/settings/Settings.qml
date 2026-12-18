// The settings window: the pages on the left, and the chosen one or the answers of the
// search on the right.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs
import qs.components as Core
import qs.modules.settings
import qs.themes.mac
import "../components"

FloatingWindow {
    id: root

    // The compositors' rules find the window by this title: it is what makes it float.
    title: "Shell settings"
    visible: SettingsState.isOpen
    onClosed: SettingsState.close()

    implicitWidth: 920
    implicitHeight: 640
    minimumSize: Qt.size(720, 480)

    // A window's blur is the compositor's, unlike the panels': niri rounds it at the
    // 10 px of its own window rule, so the corners here are those.
    readonly property int corner: 10

    // Its own corners are round, so what is behind them has to show.
    color: "transparent"
    surfaceFormat.opaque: false

    Rectangle {
        anchors.fill: parent
        radius: root.corner
        color: Mac.frosted ? Qt.alpha(Theme.surfaceContainer, Mac.glassAlpha(0.66)) : Theme.surfaceContainer
    }

    // The page is denser than the sidebar: that is where there is text to read.
    Rectangle {
        x: sidebar.width
        width: parent.width - x
        height: parent.height
        topRightRadius: root.corner
        bottomRightRadius: root.corner
        visible: Mac.frosted
        color: Qt.alpha(Theme.surfaceContainer, 0.45)
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: SettingsState.close()

        Rectangle {
            id: sidebar

            width: Theme.railWidth
            height: parent.height
            topLeftRadius: root.corner
            bottomLeftRadius: root.corner
            color: Qt.rgba(1, 1, 1, 0.04)

            Row {
                id: lights

                x: 14
                y: 14
                spacing: 8

                Rectangle {
                    width: 13
                    height: 13
                    radius: 6.5
                    color: "#ff5f57"

                    Symbol {
                        anchors.centerIn: parent
                        visible: closer.containsMouse
                        name: "close"
                        size: 9
                        weight: 3.5
                        color: Qt.rgba(0, 0, 0, 0.6)
                    }

                    MouseArea {
                        id: closer
                        anchors.fill: parent
                        anchors.margins: -4
                        hoverEnabled: true
                        onClicked: SettingsState.close()
                    }
                }

                Repeater {
                    model: 2

                    Rectangle {
                        width: 13
                        height: 13
                        radius: 6.5
                        color: Qt.rgba(1, 1, 1, 0.22)
                    }
                }
            }

            UserBlock {
                id: user
                x: 10
                anchors.top: lights.bottom
                anchors.topMargin: 12
                width: parent.width - 20
                onClicked: SettingsModel.go(0)
            }

            SearchBox {
                id: search
                x: 10
                anchors.top: user.bottom
                anchors.topMargin: 8
                width: parent.width - 20
            }

            Core.ScrollList {
                id: rail

                x: 10
                anchors.top: search.bottom
                anchors.topMargin: 10
                anchors.bottom: parent.bottom
                width: parent.width - 20
                contentHeight: pages.implicitHeight + 10
                showScrollBar: false

                Column {
                    id: pages

                    width: parent.width
                    spacing: 1

                    Repeater {
                        model: SettingsModel.pages

                        PageRow {
                            id: entry

                            required property var modelData

                            width: pages.width
                            page: entry.modelData
                            current: !SettingsState.searching && entry.modelData === SettingsModel.current
                            onClicked: SettingsModel.go(entry.modelData.index)
                        }
                    }
                }
            }

            Core.ScrollBar {
                view: rail
                anchors.right: parent.right
                anchors.top: rail.top
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 10
            }
        }

        Label {
            id: heading

            x: sidebar.width + 22
            y: 16
            width: parent.width - x - 22
            text: SettingsState.searching ? "Search" : SettingsModel.current?.title ?? ""
            size: 18
            font.weight: Font.DemiBold
        }

        Core.ScrollList {
            id: sheet

            anchors.left: sidebar.right
            anchors.right: parent.right
            anchors.top: heading.bottom
            anchors.topMargin: 12
            anchors.bottom: parent.bottom
            contentHeight: (SettingsState.searching ? answers : page).implicitHeight + 22
            showScrollBar: false

            function toTop(): void {
                sheet.contentY = 0;
            }

            Connections {
                target: SettingsState

                function onCurrentPageChanged(): void {
                    sheet.toTop();
                }

                function onSearchingChanged(): void {
                    sheet.toTop();
                }
            }

            ItemList {
                id: page

                x: 22
                width: Math.max(0, parent.width - 44)
                visible: !SettingsState.searching
                spacing: 10
                alone: true
                items: SettingsModel.current?.items ?? []
            }

            Column {
                id: answers

                x: 22
                width: page.width
                visible: SettingsState.searching

                Rectangle {
                    width: parent.width
                    height: hits.implicitHeight
                    radius: 12
                    color: Mac.film

                    Column {
                        id: hits
                        width: parent.width

                        Repeater {
                            model: SettingsModel.results

                            Result {
                                id: result

                                required property var modelData
                                required property int index

                                width: hits.width
                                hit: result.modelData
                                first: result.index === 0
                                onClicked: SettingsModel.pick(result.modelData)
                            }
                        }
                    }
                }

                Label {
                    width: parent.width
                    visible: SettingsModel.results.length === 0
                    text: `Nothing matches “${SettingsState.query.trim()}”.`
                    font.weight: Font.Normal
                    color: Mac.dim
                }
            }
        }

        Core.ScrollBar {
            view: sheet
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.top: sheet.top
            anchors.bottom: sheet.bottom
            anchors.bottomMargin: 8
        }
    }
}
