// The settings window: the list of pages on the left, the page on the right.
//
// What the pages are, what is in them and what each control does comes from
// SettingsModel. This is only what they look like.
//
// A WINDOW AND NOT A LAYER, so that it can be moved to another workspace and put
// beside the thing being changed.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs
import qs.components
import qs.modules.settings
import "../widgets"

FloatingWindow {
    id: root

    title: "Shell settings"

    implicitWidth: 820
    implicitHeight: 580
    minimumSize: Qt.size(680, 460)

    // Behind a translucent surface the window has to be told it is not opaque.
    color: "transparent"
    surfaceFormat.opaque: false

    visible: SettingsState.isOpen
    onClosed: SettingsState.close()

    Rectangle {
        anchors.fill: parent
        color: Theme.glass(Theme.surface)

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }
    }

    Rectangle {
        width: rail.width
        height: parent.height
        color: Qt.alpha(Theme.surfaceContainerHigh, 0.18)
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: SettingsState.close()

        Item {
            id: rail

            anchors.top: parent.top
            anchors.left: parent.left
            anchors.bottom: parent.bottom
            width: Theme.railWidth

            UserBlock {
                id: user

                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.railPadding

                selected: SettingsState.currentPage === 0 && !SettingsState.searching
                onClicked: SettingsModel.go(0)
            }

            SearchField {
                id: search

                anchors.top: user.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: Theme.railPadding

                placeholder: "Search"

                // Both ways: picking a result empties the query from outside.
                Component.onCompleted: text = SettingsState.query
                onTextChanged: SettingsState.query = text

                Connections {
                    target: SettingsState

                    function onQueryChanged(): void {
                        if (search.text !== SettingsState.query)
                            search.text = SettingsState.query;
                    }
                }

                onEscaped: {
                    if (text !== "")
                        clear();
                    else
                        SettingsState.close();
                }
            }

            ScrollList {
                id: railScroll

                anchors.top: search.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: Theme.railPadding

                contentHeight: railItems.implicitHeight
                showScrollBar: false

                Column {
                    id: railItems

                    width: parent.width
                    spacing: 2

                    Repeater {
                        model: SettingsModel.pages

                        NavItem {
                            required property var modelData

                            // The first page is the block at the top.
                            visible: modelData.index > 0
                            width: railItems.width
                            glyph: modelData.glyph
                            label: modelData.title
                            selected: SettingsState.currentPage === modelData.index
                                && !SettingsState.searching
                            onClicked: SettingsModel.go(modelData.index)
                        }
                    }
                }
            }

            ScrollBar {
                view: railScroll
                anchors.right: parent.right
                anchors.rightMargin: 3
                anchors.top: railScroll.top
                anchors.bottom: railScroll.bottom
            }
        }

        Header {
            id: header

            anchors.top: parent.top
            anchors.left: rail.right
            anchors.right: parent.right
            anchors.margins: Theme.groupPadding

            heading: SettingsState.searching ? "Search" : (SettingsModel.current?.title ?? "")
            onCloseRequested: SettingsState.close()
        }

        ScrollList {
            id: pageScroll

            anchors.top: header.bottom
            anchors.left: rail.right
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: Theme.groupPadding

            contentHeight: SettingsState.searching ? found.implicitHeight : page.implicitHeight
            showScrollBar: false

            // Another page starts at its top.
            Connections {
                target: SettingsState

                function onCurrentPageChanged(): void {
                    pageScroll.contentY = 0;
                }

                function onSearchingChanged(): void {
                    pageScroll.contentY = 0;
                }
            }

            ItemList {
                id: page

                width: parent.width
                visible: !SettingsState.searching
                spacing: Theme.groupSpacing
                items: SettingsModel.current?.items ?? []
            }

            Column {
                id: found

                width: parent.width
                visible: SettingsState.searching
                spacing: 2

                Repeater {
                    model: SettingsModel.results

                    Result {
                        required property var modelData

                        width: found.width
                        row: modelData
                        onClicked: SettingsModel.pick(modelData)
                    }
                }
            }
        }

        Text {
            anchors.centerIn: pageScroll
            visible: SettingsState.searching && SettingsModel.results.length === 0
            text: `Nothing matches “${SettingsState.query}”`
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            color: Theme.textOnSurfaceVariant
        }

        ScrollBar {
            view: pageScroll
            anchors.left: pageScroll.right
            anchors.leftMargin: 4
            anchors.top: pageScroll.top
            anchors.bottom: pageScroll.bottom
        }
    }
}
