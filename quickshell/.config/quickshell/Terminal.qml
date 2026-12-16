// The terminal, and the two ways this shell opens one.
//
// The one place under quickshell/ that names it. Using another terminal means
// changing this file, `terminal` in hyprland.lua and the same bind in niri's
// config.kdl, and giving it colours and a font the way kitty gets them.

pragma Singleton

import Quickshell

Singleton {
    // A program that needs a terminal to live in. Closes when it exits.
    function run(command: var): void {
        Quickshell.execDetached(["kitty", "-e", ...command]);
    }

    // Started in `directory`, and left open afterwards so the result can be read.
    function runAndHold(command: var, directory: string): void {
        Quickshell.execDetached(["kitty", "--hold", "--directory", directory, "-e", ...command]);
    }
}
