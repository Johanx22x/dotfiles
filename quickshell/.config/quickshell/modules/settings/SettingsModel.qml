// Every settings page there is, in order, and how to move between them.
//
// This is what a theme's settings window is drawn from. It has no window: what
// the pages look like, and what is around them, is settings/Settings.qml in the
// theme.
//
// APART FROM SettingsState because the pages read that one to know whether they
// are on screen, and this one holds the pages.

pragma Singleton

import Quickshell
import QtQuick
import qs.components
import qs.modules.settings.pages

Singleton {
    id: root

    // Read by shell.qml to bring this singleton into existence at startup.
    readonly property bool armed: true

    // The ones that apply to this machine. Empty until the settings are opened for
    // the first time: some of them start reading hardware as soon as they exist.
    property var pages: []

    readonly property var current: root.pages[SettingsState.currentPage] ?? null

    function go(index: int): void {
        SettingsState.query = "";
        SettingsState.currentPage = index;
    }

    // What a search result does when it is picked.
    function pick(result: var): void {
        root.go(result.page);
    }

    // ---------------- Search ----------------

    // [{ label, section, page, pageTitle, glyph }], best first.
    readonly property var results: {
        const query = SettingsState.query.trim();
        if (query === "")
            return [];

        const found = [];
        for (const page of root.pages)
            root.collect(page.items, page, "", query, found);
        found.sort((a, b) => b.score - a.score);
        return found.slice(0, 12);
    }

    function collect(items: var, page: var, section: string, query: string, out: var): void {
        for (const item of items) {
            if (!item.visible)
                continue;
            if (item.kind === "section") {
                root.collect(item.items, page, item.title, query, out);
                continue;
            }
            if (item.searchable && item.label !== "") {
                const score = Fuzzy.scoreAny(
                    [item.label, section, page.title].concat(page.keywords), query);
                if (score >= 0)
                    out.push({
                        label: item.label,
                        section: section,
                        page: page.index,
                        pageTitle: page.title,
                        glyph: item.glyph,
                        score: score
                    });
            }
            if (item.items !== undefined)
                root.collect(item.items, page, section, query, out);
        }
    }

    // ---------------- Building them ----------------

    Connections {
        target: SettingsState

        function onIsOpenChanged(): void {
            if (SettingsState.isOpen)
                maker.active = true;
            else
                SettingsState.query = "";
        }
    }

    LazyLoader {
        id: maker

        Scope {
            id: made

            // The order of the list, which is the order they are written in. The
            // first one is reached through the user's own name and picture.
            readonly property list<QtObject> all: [
                UserPage {},
                AppearancePage {},
                WallpaperPage {},
                BarPage {},
                NotificationsPage {},
                DisplayPage {},
                AudioPage {},
                RecordingPage {},
                InputPage {},
                NetworkPage {},
                BluetoothPage {},
                AppsPage {},
                KeybindsPage {},
                UpdatesPage {},
                AboutPage {}
            ]

            Component.onCompleted: {
                const shown = [];
                for (const page of made.all) {
                    if (!page.available)
                        continue;
                    page.index = shown.length;
                    shown.push(page);
                }
                root.pages = shown;
                SettingsState.registerPageTitles(shown.map(page => page.title.toLowerCase()));
            }
        }
    }
}
