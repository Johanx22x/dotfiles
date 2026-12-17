// The wallpaper page: which image is on the desktop, and whether it changes
// by itself.
//
// WHAT THIS PAGE IS NOT IS A PICKER. It carried a grid of thumbnails once,
// and choosing from it meant judging a 4K photograph at a hundred pixels
// across in a pane the width of a sidebar. Picking happens in the carousel
// now -- SUPER + SHIFT + W, themes/genesis/wallpaper -- and what is left here is
// everything AROUND the collection: where it lives, how often it changes by
// itself, and the name of the one currently on the desktop.
//
// EVERYTHING HERE GOES THROUGH wallpaper-switch, the same script the keybind
// and the rotation timer use: it is what sets the image AND regenerates the
// palette AND pushes the new accent into the compositor. Calling awww from
// here would change the picture and leave the rest of the desktop on the
// previous colours -- including this window, which is painted out of Theme.
//
// NOTHING ON THIS PAGE IS STORED IN Config. Every fact it shows already has
// an owner outside the shell -- two state files written by the script, and a
// systemd timer -- so a copy in Config would be a second answer to a question
// that already has one, and the two would drift the first time the wallpaper
// was changed from a keybind.

import Quickshell
import Quickshell.Io
import QtQuick
import qs
// WallpaperState, which the Browse button opens, and WallpaperLibrary.
import qs.modules.wallpaper
import qs.modules.settings.model

Page {
    id: root

    title: "Wallpaper"
    glyph: Icons.image
    // "rotation" and "timer" appear nowhere on the page -- the switch says
    // "Change automatically" -- and they are what someone would type after
    // remembering that the desktop changes on its own. "directory" is here for
    // the same reason: the last row says "folder".
    keywords: ["wallpaper", "background", "rotation", "timer", "random",
        "shuffle", "image", "folder", "directory", "collection"]

    // ---------------- What is applied right now ----------------
    //
    // IT IS A READING, NOT A CONTROL. WallpaperLibrary follows the state file, and the
    // script writes that after the new wallpaper has been accepted. So the name
    // changes about a second and a half after the click, and does not change at all if
    // the script failed.
    //
    // If that was the timer firing, the next one moved with it. Harmless when it was
    // the carousel, and telling the two apart is not worth more than the 4 ms.
    Connections {
        target: WallpaperLibrary

        function onCurrentPathChanged(): void {
            WallpaperRotation.probe();
        }
    }

    // ---------------- Rotation ----------------
    //
    // What it is, how to change it and when it next fires are all
    // WallpaperRotation's, which the carousel's own settings read too. This
    // page only asks it to look again.
    //
    // `onScreen` and not Component.onCompleted: every page is built when the
    // settings are first opened and kept alive, so the second fires for pages
    // nobody has looked at.
    onOnScreenChanged: {
        if (root.onScreen)
            WallpaperRotation.probe();
    }

    // ---------------- The folder ----------------
    //
    // Where the collection is and what is in it comes from WallpaperLibrary, which the
    // carousel reads as well, so the two cannot disagree.
    //
    // NOT $WALLPAPER_DIR, and that is a decision rather than an omission. The
    // script's variable changes one run, and this shell would carry whatever value it
    // had when the session started.

    // A Process where everything else on this page uses execDetached, and the
    // exit code is not the reason. "Change" has to go quiet while
    // the chooser is on screen, and `running` is the only thing that knows the
    // dialog is still open -- detached, a second click opens a second zenity,
    // and then two dialogs are racing to write the same state file.
    //
    // Deliberately no onExited handler. Config.wallpaperDir is what moves the
    // count and the carousel alike, and it fires when the folder actually
    // changed rather than when the script happened to finish -- which is also
    // the right answer for a cancelled dialog, where the script exits 0 having
    // changed nothing.
    Process {
        id: picker

        command: ["wallpaper-switch", "dir", "pick"]
    }

    // ---------------- Mode ----------------
    Section {
        title: "Mode"

        ToggleRow {
            glyph: Icons.refresh
            label: "Change automatically"
            checked: WallpaperRotation.rotating
            onToggled: value => WallpaperRotation.setRotation(value)
        }

        // A STEPPER OVER A LIST AND NOT OVER MINUTES; WallpaperRotation says
        // why the list is not evenly spaced. `display` is what the note in
        // StepperRow.qml calls a value that is not read as a number.
        //
        // Dimmed while rotation is off. The interval is still stored and
        // applies the moment it goes back on, but a frequency for something
        // that is not happening is a number with nothing to be true about.
        StepperRow {
            glyph: Icons.clock
            label: "Change every"
            enabled: WallpaperRotation.rotating

            value: WallpaperRotation.intervalIndex
            from: 0
            to: WallpaperRotation.intervals.length - 1
            step: 1
            display: WallpaperRotation.intervalText

            onMoved: index => Config.setWallpaperInterval(WallpaperRotation.intervals[index])

            hint: "Every change regenerates the whole palette with matugen — "
                + "ten template renders and a reload in four applications — "
                + "which is why the shortest offered is five minutes."
        }

        Note {
            visible: text !== ""
            text: WallpaperRotation.nextText
        }
    }

    // ---------------- Wallpaper ----------------
    //
    // RANDOM is an action on the whole section, not a setting, so it belongs to
    // the heading. The FOLDER is not a setting either: it is the scope of the
    // collection, which makes it a sentence under the rest.
    //
    // What is left is the one thing a settings window is the right place for:
    // the name of the wallpaper on the desktop, and the way to the surface
    // where a different one is chosen.
    Section {
        title: "Wallpaper"

        // NOT AN ARM-THEN-CONFIRM BUTTON. There was a ConfirmButton in
        // components/ when this note was written and there is not one now --
        // its only call site had gone and it was deleted after it -- but the
        // shape is the point and the shape outlives the file: a control that
        // arms on the first click and acts on the second is for the click you
        // should not be able to take by accident, and this one is undone by
        // browsing to the picture you had. Arming it would be ceremony around
        // a change that costs a second to reverse.
        actionText: "Random"
        actionGlyph: Icons.shuffle

        // `random` and not a random index picked here: the script refuses to
        // hand back the one that is already applied, and a button that
        // sometimes appears to do nothing is a button people press twice.
        onActionTriggered: Quickshell.execDetached(["wallpaper-switch", "random"])

        // WHAT USED TO BE HERE WAS A GRID OF THUMBNAILS, and it was the
        // second picker in a window that now has none. Choosing a wallpaper
        // happens in one place -- the fullscreen carousel, SUPER + SHIFT + W
        // -- and this page is what it always claimed to be: the settings
        // around the collection. Where it lives, how often it changes by
        // itself, and which one is on the desktop.
        //
        // THE NAME IS A READING AND THE BUTTON IS THE ACTION, which is exactly
        // what ActionRow is for. The ring on a thumbnail used to say which
        // wallpaper was applied; with no thumbnails left, the name has to say
        // it -- and it is read off the same state file the ring followed.
        ActionRow {
            glyph: Icons.image
            label: "Current"

            // The file name without its extension, which is how every other
            // surface in this shell names a wallpaper. The path itself would
            // be a line of ~/Pictures/wallpapers repeated from the line
            // below.
            description: WallpaperLibrary.currentName || "None applied yet"

            // "Browse" and not "Change": the button opens something to look
            // at, and what you do next in there is up to you -- Escape leaves
            // the desktop exactly as it was.
            actionText: "Browse"

            // The window STAYS OPEN behind the carousel. It is an ordinary
            // window and the carousel is a layer surface that covers the
            // screen and takes the keyboard, so it is hidden rather than
            // interfered with, and closing the carousel gives it back.
            onTriggered: WallpaperState.open()
        }

        // ---------------- Where the pictures come from ----------------
        //
        // A SENTENCE ABOUT THE SECTION AND NOT A SETTING: there are fifty-two
        // of them and they live here. The divider is what says it belongs to
        // the section and not to the row above it.
        Divider {}

        ButtonsRow {
            glyph: Icons.folderImage
            tone: "muted"

            // "0 images" is a complete answer to the empty case, so there is no
            // second line for it. Nothing else on this desktop prints this
            // path, so the line has to name the folder it looked in.
            text: `${WallpaperLibrary.folderLabel} · ${WallpaperLibrary.count} `
                + (WallpaperLibrary.count === 1 ? "image" : "images")

            // The word changes while zenity is up, because `picker` is a
            // Process precisely so this knows the dialog is still open -- see
            // its declaration above.
            buttons: [{
                id: "change",
                text: picker.running ? "Choosing…" : "Change",
                enabled: !picker.running
            }]

            // The dialog belongs to the script, not to this window. Same
            // argument the avatar row makes: a shell that grows its own file
            // browser has to maintain a file browser, and this one gets GTK's
            // for the price of a Process.
            onPressed: picker.running = true
        }
    }
}
