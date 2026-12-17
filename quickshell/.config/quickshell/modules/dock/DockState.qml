pragma Singleton

import Quickshell
import QtQuick
import qs
import qs.modules.launcher
import qs.modules.notifications

// What is in the dock and what each thing in it can do. Where the icons are,
// how they grow and how they move is the theme's.
Singleton {
    id: root

    // Windows of every monitor, one entry per app: the dock is one list and not
    // one per screen, so an app does not change place with the pointer.
    readonly property var windows: Compositor.windows

    // A pinned app and an open window meet on the desktop entry. An app whose
    // window has no entry still appears, under the id the window gives.
    function entryOf(id: string): var {
        return DesktopEntries.byId(id) ?? DesktopEntries.heuristicLookup(id);
    }

    function idOf(appId: string): string {
        return root.entryOf(appId)?.id ?? appId;
    }

    readonly property var items: {
        void DesktopEntries.applications.values.length;
        const open = new Map();
        for (const window of root.windows) {
            const id = root.idOf(window.appId ?? "");
            if (id === "")
                continue;
            if (!open.has(id))
                open.set(id, []);
            open.get(id).push(window);
        }
        const out = [];
        for (const id of Config.dockPinned ?? []) {
            // Pinned and not installed here: a gap in the dock helps nobody.
            if (root.entryOf(id) || open.has(id))
                out.push(root.describe(id, true, open.get(id) ?? []));
            open.delete(id);
        }
        for (const [id, windows] of open)
            out.push(root.describe(id, false, windows));
        return out;
    }

    function describe(id: string, pinned: bool, windows: var): var {
        const entry = root.entryOf(id);
        return {
            id: id,
            name: entry?.name ?? windows[0]?.title ?? id,
            icon: entry?.icon ?? id,
            pinned: pinned,
            running: windows.length > 0,
            focused: windows.some(window => window.activated)
        };
    }

    function toplevels(id: string): var {
        // Built by hand: what a filter gives back from a list of QML's has no flatMap.
        const out = [];
        for (const window of root.windows) {
            if (root.idOf(window.appId ?? "") === id)
                out.push(...(window.toplevels ?? []));
        }
        return out;
    }

    // ---------------- Opening and closing -----------------------------------

    // An open app comes forward, one window further on every click. A closed
    // one starts.
    function activate(id: string): void {
        const all = root.toplevels(id);
        if (all.length === 0) {
            root.launch(id);
            return;
        }
        const at = all.findIndex(toplevel => toplevel.activated);
        all[(at + 1) % all.length].activate();
    }

    function launch(id: string): void {
        const entry = root.entryOf(id);
        if (entry)
            LauncherState.launch(entry);
    }

    function quit(id: string): void {
        for (const toplevel of root.toplevels(id))
            toplevel.close();
    }

    // Files dropped on an icon are opened with that app, through the same
    // program the desktop opens them with everywhere else.
    function openWith(id: string, urls: var): void {
        Quickshell.execDetached(["gtk-launch", id, ...urls.map(String)]);
    }

    // ---------------- What stays --------------------------------------------

    function pinned(id: string): bool {
        return (Config.dockPinned ?? []).includes(id);
    }

    function pin(id: string): void {
        if (!(Config.dockPinned ?? []).includes(id))
            Config.dockPinned = [...(Config.dockPinned ?? []), id];
    }

    function unpin(id: string): void {
        Config.dockPinned = (Config.dockPinned ?? []).filter(known => known !== id);
    }

    // The order of what is on screen. An app pinned here and missing from this
    // machine is not on screen, and keeps its place after the ones that are.
    function reorder(ids: var): void {
        const rest = (Config.dockPinned ?? []).filter(id => !ids.includes(id));
        Config.dockPinned = [...ids, ...rest];
    }

    // ---------------- Badges ------------------------------------------------

    // Notifications still on screen, counted by the app that sent them.
    readonly property var badges: {
        const counts = {};
        for (const notification of NotificationDaemon.tracked.values) {
            const id = root.idOf(notification.desktopEntry || notification.appName || "");
            counts[id] = (counts[id] ?? 0) + 1;
        }
        return counts;
    }
}
