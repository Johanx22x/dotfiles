// The opacity and the font, which the shell shares with the terminal, the
// browser and the compositor: ~/.local/state/desktop-opacity and desktop-font,
// written by the scripts of the same names. Read through Config.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // ---------------- Appearance ----------------

    // The transparency of the whole desktop, not just of this shell: the bar
    // and everything sharing its glass, kitty, Zen's sidebar, and the windows
    // whose alpha Hyprland provides.
    //
    // IT IS NOT STORED IN Config.qml'S JSON. Four programs need to read this value and only one of them is
    // the shell, so the store is a file all four can reach --
    // ~/.local/state/desktop-opacity, one number, no hash in the path (see
    // the note about statePath in Config.qml) and no JSON to parse from Lua.
    //
    // The `desktop-opacity` script is the only writer. This property is a
    // read of what it wrote, so a value set from a terminal moves the bar as
    // surely as the settings window does.
    //
    // Read by Theme.glass(). A fraction here, a percentage in the settings
    // window: 85 is a number a person can hold, 0.85 is one they translate.
    readonly property real opacityDefault: 0.85

    property real opacity: root.opacityDefault

    // Set it. Everything that follows from it -- the shell's own surfaces
    // included -- comes back through the file.
    //
    // THE ASSIGNMENT IS IMMEDIATE AND THE PUSH IS DEBOUNCED, which is the
    // whole reason this is not simply bound to the file. The stepper repeats
    // while held, sixteen steps a second: pushing on each one would spawn
    // sixteen processes a second, each signalling every kitty on the machine.
    // The shell reacts to the property now, and the rest of the desktop
    // catches up once the value settles.
    function setOpacity(value: real): void {
        root.opacity = Math.round(value * 100) / 100;
        pushTimer.restart();
    }

    Timer {
        id: pushTimer

        interval: 150
        onTriggered: Quickshell.execDetached(["desktop-opacity", root.opacity.toFixed(2)])
    }

    FileView {
        id: opacityFile

        path: `${Paths.stateDir}/desktop-opacity`
        watchChanges: true
        // Absent until the script has run once, which is not an error: the
        // property already holds the same default the script does.
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.adoptFile()
    }

    // Take the value from the file, unless one of our own is still on its way
    // out -- otherwise the write we are about to make would be overwritten by
    // the file we are about to write, and a held-down stepper would fight
    // itself.
    function adoptFile(): void {
        if (pushTimer.running)
            return;

        const parsed = parseFloat(opacityFile.text());
        if (!isNaN(parsed) && parsed > 0 && parsed <= 1)
            root.opacity = parsed;
    }

    // ---------------- Type ----------------
    //
    // Size and family, in the same shape as the opacity above and for the
    // same reason: the terminal has to agree with the shell about them, so
    // the store is a file both can reach and the `desktop-font` script is the
    // only writer. Theme.qml's own note is the origin of this -- "kitty
    // measures in points... change it here only if kitty changes" -- and this
    // is that instruction made mechanical rather than remembered.
    //
    // THE FAMILY IS NOT FREE, and the settings window offers only the list
    // the script accepts. Every icon in this shell is a Nerd Font codepoint
    // drawn as text in Theme.fontFamily; a family without the glyph set turns
    // the whole desktop into tofu. The list is the JetBrainsMono Nerd Font
    // variants, which still leaves the choice that matters: monospaced or
    // proportional, ligatures or not.
    readonly property int fontSizeDefault: 11
    readonly property string fontFamilyDefault: "JetBrainsMono Nerd Font"

    property int fontSize: root.fontSizeDefault
    property string fontFamily: root.fontFamilyDefault

    function setFont(size: int, family: string): void {
        root.fontSize = size;
        root.fontFamily = family;
        fontPushTimer.restart();
    }

    Timer {
        id: fontPushTimer

        interval: 150
        onTriggered: Quickshell.execDetached(["desktop-font", String(root.fontSize), root.fontFamily])
    }

    FileView {
        id: fontFile

        path: `${Paths.stateDir}/desktop-font`
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.adoptFont()
    }

    // Two lines, size then family -- see the script. Anything malformed is
    // ignored rather than half-applied: a font size of NaN is a shell with no
    // text in it, and there would be no way left to open the window that
    // fixes it.
    function adoptFont(): void {
        if (fontPushTimer.running)
            return;

        const lines = (fontFile.text() || "").split("\n");
        const size = parseInt(lines[0]);
        const family = (lines[1] || "").trim();

        if (!isNaN(size) && size >= 8 && size <= 16)
            root.fontSize = size;
        if (family !== "")
            root.fontFamily = family;
    }
}
