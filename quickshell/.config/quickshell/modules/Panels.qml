// WHICH PANEL IS HANGING FROM WHICH BAR.
//
// A panel is anything a theme shows in its bar's popout and gives a name to: a
// dashboard, a notification history, a widgets board. The core does not know
// which ones exist. A theme invents the name, lists it as an action in its
// manifest, and puts a PanelBinding on the bar that draws it; from then on the
// shortcut, a click and Surfaces all reach it through here.
//
// ONE AT A TIME, because a bar has one popout.
//
// IT IS HERE AND NOT IN THE POPOUT because a panel follows the focus. There is
// one popout per bar and each can see only itself, so none of them can answer
// "it is up over there, bring it here".

pragma Singleton

import Quickshell
import QtQuick
import qs

Singleton {
    id: root

    // The panel that is up, and the connector name of the bar drawing it. Both
    // empty when none is.
    property string open: ""
    property string screen: ""

    // Which panels some bar on screen can draw right now, as a count per name.
    // PanelBinding keeps it.
    property var drawable: ({})

    function canOpen(panel: string): bool {
        return (root.drawable[panel] ?? 0) > 0;
    }

    function offer(panel: string, change: int): void {
        const next = Object.assign({}, root.drawable);
        next[panel] = (next[panel] ?? 0) + change;
        root.drawable = next;
    }

    function isOn(panel: string, screen: string): bool {
        return root.open === panel && screen !== "" && root.screen === screen;
    }

    // A click lands on one bar and names it. A shortcut does not, and goes where
    // the focus is: see panelScreen in Screens.qml.
    function openOn(panel: string, screen: string): void {
        root.screen = screen;
        root.open = panel;
    }

    function toggleOn(panel: string, screen: string): void {
        if (root.isOn(panel, screen))
            root.close();
        else
            root.openOn(panel, screen);
    }

    function toggle(panel: string): void {
        root.toggleOn(panel, Screens.panelScreen?.name ?? "");
    }

    function close(): void {
        root.open = "";
        root.screen = "";
    }

    // AND IT MOVES, off the settled answer rather than the live one: a focus that
    // follows the mouse must not drag a panel across on its way past. See
    // settledPanelScreen in Screens.qml.
    Connections {
        target: Screens

        function onSettledPanelScreenChanged(): void {
            const moved = Screens.settledPanelScreen?.name ?? "";
            if (root.open !== "" && moved !== "")
                root.screen = moved;
        }
    }
}
