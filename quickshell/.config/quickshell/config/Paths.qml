// Where the files this shell shares with the scripts live.
//
// A file of its own so that the stores next door and Config.qml can all read it
// without any of them depending on another.

pragma Singleton

import Quickshell

Singleton {
    id: root

    // Where the cross-application state files live. Not statePath(): that
    // hashes the entry point into the directory name, and a script run from a
    // terminal has no way to compute the same hash. See the note about
    // statePath at the top of Config.qml.
    readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || `${Quickshell.env("HOME")}/.local/state`

    // Same idea for the caches wallpaper-switch writes. Kept beside stateDir
    // rather than spelled out where it is used, for the same reason: a script
    // and this shell have to agree on the path or neither finds the other's
    // files.
    readonly property string cacheDir: Quickshell.env("XDG_CACHE_HOME") || `${Quickshell.env("HOME")}/.cache`
}
