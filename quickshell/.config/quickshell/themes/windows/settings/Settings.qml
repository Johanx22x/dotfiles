// The settings window, drawn as Windows 11's own.
//
// What the pages are and what each control does is SettingsModel's.
//
// One ground runs under both panes, with no line down the side of the navigation:
// in every photograph of Windows only the cards come forward. The top 48 pixels
// are its title bar, which the compositor does not draw, so the caption and the
// close button are drawn here.

pragma ComponentBehavior: Bound

import Quickshell
import QtQuick
import qs
import qs.components
import qs.modules.settings
import qs.themes.windows
import "../widgets"

FloatingWindow {
    id: root

    title: "Shell settings"
    visible: SettingsState.isOpen
    onClosed: SettingsState.close()

    // Room for the 320 of the navigation pane beside cards wide enough to keep
    // their controls at the right of their text.
    implicitWidth: 1040
    implicitHeight: 680
    minimumSize: Qt.size(760, 480)

    // For the rounded corners. The ground itself is solid: Johan preferred it to
    // the mica that Windows has here.
    color: "transparent"
    surfaceFormat.opaque: false

    Rectangle {
        anchors.fill: parent
        radius: Fluent.overlayRadius
        color: Theme.surface
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: SettingsState.close()

        Text {
            x: Theme.railPadding
            height: Fluent.captionHeight
            verticalAlignment: Text.AlignVCenter
            text: "Settings"
            font.family: Theme.fontFamily
            font.pointSize: Fluent.captionSize
            color: Theme.textOnSurface
        }

        CloseButton {
            anchors.right: parent.right
            onClicked: SettingsState.close()
        }

        // ---------------- The navigation pane ----------------

        UserBlock {
            id: user

            x: Theme.railPadding
            y: Fluent.userBlockTop
            width: Theme.railWidth - 2 * Theme.railPadding
            selected: SettingsState.currentPage === 0 && !SettingsState.searching
            onClicked: SettingsModel.go(0)
        }

        SearchField {
            id: search

            anchors.top: user.bottom
            anchors.topMargin: Theme.railPadding
            anchors.left: user.left
            anchors.right: user.right
            placeholder: "Find a setting"

            onEscaped: {
                if (SettingsState.query === "")
                    SettingsState.close();
                else
                    SettingsState.query = "";
            }

            // The query is kept outside the window, so that it is still there after
            // a theme change, and choosing a result empties it.
            Component.onCompleted: search.text = SettingsState.query
            onTextChanged: SettingsState.query = search.text

            Connections {
                target: SettingsState

                function onQueryChanged(): void {
                    if (SettingsState.query !== search.text)
                        search.text = SettingsState.query;
                }
            }
        }

        ScrollList {
            id: pane

            anchors.top: search.bottom
            anchors.topMargin: Fluent.controlPaddingH
            anchors.left: user.left
            anchors.right: user.right
            anchors.bottom: parent.bottom
            anchors.bottomMargin: Theme.railPadding
            contentHeight: entries.implicitHeight
            showScrollBar: false

            Column {
                id: entries

                width: parent.width

                Repeater {
                    model: SettingsModel.pages

                    NavItem {
                        id: entry

                        required property var modelData

                        width: entries.width
                        // The first page is the account, above.
                        visible: entry.modelData.index !== 0
                        glyph: entry.modelData.glyph
                        label: entry.modelData.title
                        selected: entry.modelData === SettingsModel.current && !SettingsState.searching
                        onClicked: SettingsModel.go(entry.modelData.index)
                    }
                }
            }
        }

        ScrollBar {
            view: pane
            anchors.left: pane.right
            anchors.top: pane.top
            anchors.bottom: pane.bottom
        }

        // ---------------- The page ----------------

        Header {
            id: heading

            x: Theme.railWidth + Theme.groupPadding
            y: Fluent.pageTitleTop
            width: sheet.width
            text: SettingsState.searching ? "Search results" : SettingsModel.current?.title ?? ""
        }

        ScrollList {
            id: sheet

            anchors.top: heading.bottom
            anchors.topMargin: Theme.groupPadding
            anchors.left: heading.left
            anchors.bottom: parent.bottom
            // A page does not grow past the width Windows gives its own.
            width: Math.min(Fluent.pageMaxWidth, parent.width - heading.x - Theme.groupPadding - Fluent.scrollGutter)
            contentHeight: (SettingsState.searching ? found : page).implicitHeight + Theme.groupPadding
            showScrollBar: false

            Connections {
                target: SettingsState

                function onCurrentPageChanged(): void {
                    sheet.contentY = 0;
                }

                function onSearchingChanged(): void {
                    sheet.contentY = 0;
                }
            }

            ItemList {
                id: page

                width: parent.width
                visible: !SettingsState.searching
                items: SettingsModel.current?.items ?? []
            }

            Column {
                id: found

                width: parent.width
                visible: SettingsState.searching

                Repeater {
                    model: SettingsModel.results

                    Result {
                        id: result

                        required property var modelData

                        width: found.width
                        hit: result.modelData
                        onActivated: SettingsModel.pick(result.modelData)
                    }
                }

                Text {
                    visible: SettingsModel.results.length === 0
                    text: `No results for “${SettingsState.query}”`
                    font.family: Theme.fontFamily
                    font.pointSize: Fluent.bodySize
                    color: Theme.textOnSurfaceVariant
                }
            }
        }

        ScrollBar {
            view: sheet
            anchors.right: parent.right
            anchors.rightMargin: 2
            anchors.top: sheet.top
            anchors.bottom: sheet.bottom
        }
    }
}
