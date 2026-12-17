// What a right click on a tray icon does when the item has no D-Bus menu,
// for every theme's tray.
//
// The themes draw the icons and the menu. This covers the one case
// SystemTrayItem cannot: an item with no D-Bus menu may still have a menu of
// its own. Wine's tray icons are like that -- a Windows program draws its own
// context menu, so win32u publishes no dbusmenu and only answers the
// ContextMenu(x, y) method. Quickshell has no binding for that method, so
// `tray-context-menu` calls it.
//
// The menu then opens as a window of the program, which is why the
// compositor needs a rule for it: see the HoYoPlay rule in niri's config.kdl.

pragma Singleton

import Quickshell
import Quickshell.Services.SystemTray

Singleton {
    // Right click on an item without a D-Bus menu: ask it to open its own.
    // `x` and `y` are screen coordinates. An item that has no menu of any
    // kind just ignores the call, so asking costs nothing.
    function openOwnMenu(item: SystemTrayItem, x: real, y: real): void {
        Quickshell.execDetached(["tray-context-menu", item.id, String(Math.round(x)), String(Math.round(y))]);
    }
}
