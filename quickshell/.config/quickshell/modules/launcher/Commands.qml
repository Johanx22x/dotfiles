// The launcher's command mode: what typing ">" offers.
//
// These are the shell's OWN actions, kept apart from the application list on
// purpose. An application launcher that also answers to verbs ends up ranking
// "Wallpaper" against a program called Wallpaper and getting it wrong; the
// ">" prefix says which of the two lists is being searched, so neither has to
// guess.
//
// WHAT IS AND IS NOT HERE
// Every entry is something this setup can already do -- each one wraps a
// script or a service that exists. Deliberately absent:
//
//   - Light / dark mode. wallpaper-switch runs matugen with `--mode dark`
//     hardcoded and every template is written for a dark surface, so a light
//     switch here would be a button that half works.
//   - A transparency control. Theme.glassAlpha is tied to ignore_alpha in
//     hyprland.lua -- the two have to move together or the rounded corners
//     go jagged again -- and a slider that silently breaks the edges is
//     worse than no slider.
//   - Anything that locks the session, which was ruled out for this setup.

pragma Singleton

import Quickshell
import QtQuick
// Icons lives at the root of the config: a singleton is not in scope just
// because it is one. Without this the entries below build with an undefined
// glyph and the whole list comes out empty, with a single ReferenceError as
// the only clue.
import qs
// The carousel's state singleton, which is what the wallpaper entry opens.
// A singleton is not in scope just because it is one -- its directory has to
// be imported, exactly like Icons above.
import qs.modules.wallpaper

Singleton {
    id: root

    // `picker` names a second screen the command opens instead of running
    // straight away. Empty means it acts immediately and closes the launcher.
    readonly property var entries: [
        {
            id: "wallpaper",
            name: "Wallpaper",
            // The folder is a setting, so the description reads it rather
            // than naming one. A ~ for $HOME because that is how a person
            // writes the path they are being shown.
            description: `Browse ${Config.wallpaperDir.replace(Quickshell.env("HOME"), "~")} full screen`,
            glyph: Icons.image,
            // NO LONGER A PICKER. This used to open a strip of small
            // thumbnails inside the launcher panel; it now closes the launcher
            // and raises the carousel, which shows the pictures at a size you
            // can actually judge them at. See themes/genesis/wallpaper.
            picker: ""
        },
        {
            id: "random",
            name: "Random wallpaper",
            description: "Switch to a random one and recolour everything",
            glyph: Icons.shuffle,
            picker: ""
        },
        {
            id: "gamescope",
            name: "Gamescope options",
            description: "Copy the Steam launch options to the clipboard",
            glyph: Icons.gamepad,
            picker: ""
        },
        {
            id: "clipboard",
            name: "Clipboard history",
            description: "Past entries, through cliphist",
            glyph: Icons.clipboard,
            picker: "clipboard"
        },
        {
            id: "reload",
            name: "Reload shell",
            description: "Re-read the Quickshell configuration",
            glyph: Icons.refresh,
            picker: ""
        },
        {
            id: "colour",
            name: "Colour picker",
            description: "Pick a colour off the screen and copy it as hex",
            glyph: Icons.palette,
            picker: ""
        }
    ]

    function search(query: string): var {
        const q = query.trim().toLowerCase();
        if (q === "")
            return root.entries;

        return root.entries.filter(e => e.name.toLowerCase().includes(q) || e.id.includes(q));
    }

    // Puts a clipboard history entry back on the clipboard. `preview` is
    // cliphist's one-line description of it.
    //
    // THE TYPE IS NAMED, because left alone wl-copy guesses it from the content
    // and offers nothing else. "070707" is the magic number of a cpio archive
    // and a single letter is an octet-stream, so picking either one left a
    // clipboard that no text field would paste. Text is text whatever it looks
    // like; only HTML that a browser copied as HTML stays HTML.
    //
    // THROUGH A FILE, so an entry that has since left the store leaves the
    // clipboard alone instead of emptying it.
    function restoreClipboard(id: string, preview: string): void {
        const binary = preview.match(/^\[\[ binary data .* (png|jpe?g|webp|bmp|gif) /);

        let type = "text/plain";
        if (binary !== null)
            type = `image/${binary[1].replace("jpg", "jpeg")}`;
        else if (preview.startsWith("[[ binary data "))
            type = "";      // neither text nor an image we know: let it guess
        else if (preview.startsWith("<meta http-equiv=\"content-type\""))
            type = "text/html";

        Quickshell.execDetached(["sh", "-c", `
            entry=$(mktemp) || exit 1
            trap 'rm -f "$entry"' EXIT
            cliphist decode "$1" > "$entry" && [ -s "$entry" ] || exit 1
            wl-copy \${2:+--type "$2"} < "$entry"
        `, "restore-clipboard", id, type]);
    }

    // Runs a command that has no picker behind it.
    function run(id: string): void {
        switch (id) {
        case "wallpaper":
            // The launcher has already closed itself by the time this runs --
            // see activate() in Launcher.qml -- so the carousel is not opening
            // underneath a panel that still holds the keyboard.
            WallpaperState.open();
            break;

        case "random":
            Quickshell.execDetached(["wallpaper-switch", "random"]);
            break;

        case "gamescope":
            // The same string the bar's button used to copy before it was
            // taken off, kept identical so the muscle memory of pasting it
            // into Steam still works.
            Quickshell.clipboardText = `${Quickshell.env("HOME")}/.local/bin/gs -- %command%`;
            Quickshell.execDetached(["notify-send", "-t", "2000", "-a", "Quickshell", "-i", "input-gaming", "Copied to clipboard", "Paste it in Steam: Properties > Launch options"]);
            break;

        case "reload":
            Quickshell.reload(false);
            break;

        case "colour":
            // hyprpicker does the whole job itself: -a copies the value,
            // -n raises a notification (which this shell's own daemon draws)
            // and -f hex fixes the format. Nothing to capture or parse on
            // this side.
            Quickshell.execDetached(["hyprpicker", "-a", "-n", "-f", "hex"]);
            break;
        }
    }
}
