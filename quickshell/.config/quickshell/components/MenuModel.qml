// A menu that an application in the tray offers, one level at a time: its entries, the
// way into a submenu and the way back. It draws nothing.
//
// An entry is a QsMenuEntry: `text`, `icon`, `enabled`, `isSeparator`, `hasChildren` and
// `checkState` are what there is to draw.
//
// Quickshell can also show these in a native menu. That one is drawn by Qt, and looks
// like no theme at all.

import Quickshell

Scope {
    id: root

    // The menu of the tray item, SystemTrayItem.menu.
    required property var handle

    readonly property var entries: opener.children

    // Inside a submenu, so there is somewhere to go back to.
    readonly property bool nested: root.path.length > 0

    // The submenus that were opened, the current one last.
    property var path: []

    // Something was chosen and the menu has done its job.
    signal done

    function activate(entry: var): void {
        if (entry.hasChildren) {
            root.path = root.path.concat([entry]);
            return;
        }

        entry.triggered();
        root.done();
    }

    function back(): void {
        root.path = root.path.slice(0, -1);
    }

    onHandleChanged: root.path = []

    // Held for as long as this exists, submenu or not. Quickshell lets go of the whole
    // menu when nothing has its root open, and a submenu then comes up empty.
    QsMenuOpener {
        menu: root.handle
    }

    QsMenuOpener {
        id: opener

        menu: root.nested ? root.path[root.path.length - 1] : root.handle
    }
}
