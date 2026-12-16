// Whether the settings window is up.
//
// Same shape as CheatsheetState and PowerMenuState -- a flag plus an
// IpcHandler -- so the bind in hyprland.lua is just
//
//   qs ipc call settings toggle
//
// NO MUTUAL EXCLUSION, unlike the cheatsheet and the power menu. Those are
// layer surfaces that take an exclusive keyboard grab, so two of them up at
// once is two surfaces fighting over the keyboard. This is an ordinary window:
// the compositor stacks it, focuses it and closes it like any other, and it has
// no more claim on the rest of the shell than a terminal does. It is therefore
// NOT one of the five surfaces modules/Surfaces.qml keeps to one at a time, and
// nothing in this shell ever closes it -- a window that vanished because a key
// was pressed somewhere else is a window that loses work.
//
// ONE THING STILL WATCHES THIS FLAG, and it is the pointer rather than the
// keyboard: opening this window dismisses whatever the bars have hanging off
// them, because an open popout is backed by a full-screen click catcher on the
// Top layer and Top is above every ordinary window. The whole of that argument
// is the last clause in Surfaces, which is also where it can be seen not to be
// the same rule as the four grabbing surfaces above it.
//
// DO NOT name an IPC function `show`: `qs ipc show` is a CLI subcommand and
// it swallows the call, printing the handler listing and exiting 0. See
// CheatsheetState.

pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool isOpen: false

    // Which page the rail has selected, as an index into the order the pages
    // are declared in SettingsModel.qml.
    //
    // IT LIVES HERE AND NOT IN THE WINDOW because the pages need it and the
    // pages are separate files: a page decides whether it is on screen by
    // comparing this against its own index, which is what lets the window
    // build the rail by walking the pages rather than by carrying a list of
    // them. It also survives the window being closed and reopened, which is
    // what you want -- coming back to where you were beats coming back to the
    // top every time.
    property int currentPage: 0

    // What is being searched for. Here and not in the window, so that it outlives a
    // theme change made from inside it.
    property string query: ""
    readonly property bool searching: root.query.trim() !== ""

    function open(page: int): void {
        root.currentPage = page;
        root.isOpen = true;
    }

    // ---------------- Opening a page by NAME ----------------
    //
    // What a THEME has to use. Page indices are positions in the rail, and the
    // rail is shortened by availability -- a page the compositor cannot back
    // is left out entirely and everything after it renumbers. A theme that
    // wrote `open(9)` for the network list would open the wrong page on the
    // machine where a page above it is missing, and the wrong page looks
    // exactly like the right one until somebody reads it.
    //
    // The titles arrive from the window when its page host builds, which is
    // the first time the window opens -- pages sit behind a Loader on
    // `everOpened`. So a name asked for before that is PARKED rather than
    // dropped: opening the window is what builds the pages, building the pages
    // is what registers the titles, and registering resolves the parked name.
    // The window opens on the page that was asked for either way.
    property var pageTitles: []
    property string pendingPage: ""

    function openPage(title: string): void {
        const want = title.toLowerCase();
        const i = root.pageTitles.indexOf(want);
        if (i >= 0) {
            root.open(i);
            return;
        }
        root.pendingPage = want;
        root.isOpen = true;
    }

    // Called once by the window's page host. Unknown names fall through to
    // page 0 rather than erroring, because by the time this can say "no such
    // page" the window is already on screen and SOMETHING has to be current.
    function registerPageTitles(titles: var): void {
        root.pageTitles = titles;
        if (root.pendingPage === "")
            return;
        const i = titles.indexOf(root.pendingPage);
        root.pendingPage = "";
        if (i >= 0)
            root.currentPage = i;
    }

    function close(): void {
        root.isOpen = false;
    }

    function toggle(): void {
        root.isOpen = !root.isOpen;
    }

    IpcHandler {
        target: "settings"

        // Open straight at a page, by its position in the rail. What it buys
        // is a bind that goes where you were already going --
        // `qs ipc call settings page 6` for the network list -- instead of
        // opening the window and then navigating it.
        //
        // AN INDEX AND NOT A NAME, which is the uncomfortable half: the order
        // is declared in SettingsModel.qml and a page inserted in the middle
        // renumbers everything after it. A name would be stable, but the
        // window builds its rail by walking the pages rather than by holding
        // a list of them, so there is nothing here that knows their names
        // until they exist. Out of range is ignored rather than clamped: 99
        // is a typo, and landing on the last page would hide it.
        function page(index: int): void {
            // Before the window has been opened once there are no pages to count.
            const known = root.pageTitles.length;
            if (index < 0 || (known > 0 && index >= known))
                return;
            root.open(index);
        }

        function toggle(): void {
            root.toggle();
        }

        function close(): void {
            root.close();
        }
    }
}
