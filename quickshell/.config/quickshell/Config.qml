// -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
// QUICKSHELL - user preferences
// -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- -- --
//
// The handful of decisions that are a matter of taste rather than of design,
// kept on disk so the settings window can change them at runtime and they
// survive a restart.
//
// TWO STORES, not one, and the split is not arbitrary. Everything that only
// the shell cares about lives in the JSON at the bottom of this file. The
// desktop opacity does not: kitty, Zen and Hyprland read it too, so it lives
// in a file of its own that all four can reach. See the note on it below.
//
// WHAT BELONGS HERE AND WHAT DOES NOT
// Theme.qml is the design system: every constant in it is a decision with a
// reason written next to it, and exposing those as knobs would turn a
// coherent look into 40 sliders that can only make it worse. What lands here
// is the narrower set where there is no right answer -- 24-hour clock or 12,
// how long a notification stays up -- plus the one appearance value that is
// genuinely a preference rather than a decision, the transparency.
//
// Adding an option is three steps: a property below, a row in the settings
// window, and the binding that reads it. If the third step is not obvious --
// if nothing in the shell can react to the value changing -- it is not ready
// to be an option.
//
// WHY THE STATE DIRECTORY AND NOT ~/.config/quickshell
// Same reason NotificationState gives for notifications.json: the config
// directory is a stow tree of symlinks into a git repo, and a file the shell
// rewrites every time a switch is flipped does not belong in one.
//
// WHY THIS IS A SINGLETON READ IN-PROCESS AND NOT A FILE TWO PROCESSES SHARE
// The obvious shape -- and the one end-4's dots use -- is a separate
// `qs -p settings.qml` process talking to the shell through this file. That
// does not work here, and the reason is worth writing down because it fails
// silently: statePath() resolves under by-shell/<hash>, and the hash is per
// ENTRY POINT. Measured: the shell gets 73b54eaf..., a second process started
// from a .qml file in the same directory gets 919a9676.... Two files, both
// written, neither one read by the other.
//
// So the settings window lives inside the shell process (see
// modules/settings/), which also means it needs no synchronisation at all:
// flipping a switch assigns to a property that every binding already watches,
// and the write below is only about surviving a restart.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // The initial values, as readonly constants.
    //
    // FIVE OF THEM ARE READ and the rest are not, which is a change: this
    // block existed so that "restore defaults" had something to restore FROM,
    // and that control is gone -- see the commit that removed it and the note
    // at the top of AboutPage.qml. What still reads this is the four values
    // whose live property is initialised from it (the opacity, the type size
    // and family, the border) and `barWidgets`, which is the seed a bar that
    // has never been touched follows and is the one entry here that is a
    // decision rather than a starting point.
    //
    // The rest are now the same numbers the JsonAdapter below declares,
    // written twice. They are left where they are on purpose rather than
    // deleted in the same breath as the function that used them: each one
    // carries the reasoning for the value next to it, that reasoning is worth
    // keeping, and its home is the adapter property it explains rather than
    // this block. Moving them is a separate edit to this file and this is not
    // the commit to make it in.
    readonly property var defaults: ({
        opacity: 0.85,
        fontSize: 11,
        fontFamily: "JetBrainsMono Nerd Font",
        borderSize: 2,
        use24Hour: true,
        showDate: true,
        // THREE, ONE PER URGENCY, and the middle one keeps the bare name it
        // has always had: a file written before the other two existed says
        // `notificationTimeout: 6` and meant "how long an ordinary
        // notification stays up", which is exactly what it still lands on.
        // Nothing to migrate.
        //
        // The other two default to what the code used to hardcode -- low
        // shared the one setting, critical was 30 seconds inside
        // NotificationCard -- so adding the controls moves nothing until
        // somebody moves it.
        notificationTimeoutLow: 10,
        notificationTimeout: 10,
        notificationTimeoutCritical: 30,
        // Evening to morning, which is the only schedule anybody sets. See
        // the note on `dueNow` in NightLight.qml about why a window whose
        // start is later than its end is the normal case here rather than a
        // mistake to guard against.
        nightLightScheduled: false,
        nightLightFrom: 20 * 60,
        nightLightTo: 7 * 60,
        // Empty means "work it out", which is what Screens.qml did on its own
        // before this was a choice, and what every single-monitor machine
        // wants. An empty bar list means "the main monitor only", which is
        // where the bar has always been.
        mainMonitor: "",
        barMonitors: [],
        // And an empty replay monitor means nobody has chosen one yet, which
        // leaves the buffer on whichever screen the shell is on -- where it has
        // always been pointed.
        replayMonitor: "",
        // Recording. Armed is the resting state; 0 seconds means nobody has
        // chosen a length and 30 is used; an empty codec is gsr's own auto;
        // an empty directory is the one the recorder has always written to;
        // and an empty microphone is the system default rather than "none".
        // See the Recording section below for each of them.
        replayEnabled: true,
        replaySeconds: 0,
        replayStorage: "ram",
        replayDirectory: "",
        recordingDirectory: "",
        recordingContainer: "mp4",
        recordingFramerate: 60,
        recordingCodec: "",
        recordingBitrateMode: "cbr",
        recordingBitrate: 40000,
        recordingQuality: "very_high",
        recordingDesktopAudio: true,
        recordingMicrophone: true,
        recordingMicrophoneDevice: "",
        recordingAudioCodec: "aac",
        // The set a bar starts with, and the only thing in this file that
        // decides what a NEW bar shows. Every bar keeps its own copy from the
        // first switch touched on it, so this is a seed and not a live value:
        // changing it moves the bars nobody has customised and leaves the rest
        // alone. See the widget section below for the whole shape.
        //
        // WHY THESE EIGHT AND NOT ALL TEN. ONE SEED SERVES TWO BARS THAT WANT
        // DIFFERENT THINGS, and every line below is that tension. It is what a
        // fresh clone comes up with -- the FIRST bar, the only one most
        // machines will ever have, and the whole of what somebody who has just
        // installed this sees. It is also what a fourth monitor plugged in at
        // somebody else's desk arrives with, where the question is whether a
        // SECOND copy of a widget, beside the first, is worth anything. Where
        // the two answers differ, the first bar wins: it is the one that is
        // always there, and the fourth screen is the one with somebody sitting
        // in front of it who has already seen what the widget does.
        //
        // Three of them read the screen they are on, so a second copy says
        // something new either way: the focused window title, and the clock
        // and the logo that make a strip of pixels read as this desktop's bar
        // rather than as a gap. Four more are ways back rather than readings
        // -- see the notes on `notifications` and `updates` below for the
        // last two. The settings button is the only pointer-reachable way
        // into this window, which is the same argument the power button
        // already wins; the tray is where an application with no window of
        // its own lives, and a session where Discord is minimised to a tray
        // that is not drawn is a session with no way to reach it.
        //
        // THE ISLAND IS THE ONE THE SECOND-COPY QUESTION GETS WRONG, and it is
        // on. That it narrates the desktop and there is only one desktop is
        // still true -- its own header has been making that argument since the
        // bar learned to repeat, and a fourth island is a fourth copy of one
        // sentence. What that question leaves out is the first bar. Off there
        // costs the shipped desktop its volume acknowledgement, its capture
        // indicator and what is playing -- the whole ladder in IslandState.qml
        // -- on the one screen where none of it is a repeat, and it costs it
        // the centre of the bar, which the rest of the layout is arranged
        // around being occupied. SUPER + D still opens the dashboard with the
        // island off, but a keybind is not a readout: nothing is on screen, so
        // nothing prompts you to look.
        //
        // THE ASYMMETRY IS WHAT DECIDES IT. A duplicate island on a second
        // screen is one switch away from gone, thrown by somebody who has
        // watched it narrate for a while and knows they do not want two. A
        // first bar with no island is a feature nobody finds, because there is
        // nothing drawn to suggest the switch exists. Being wrong towards ON
        // costs a click; being wrong towards OFF costs the feature. So this
        // seed is wrong towards ON.
        //
        // The two that start off are the two with nothing to lose by it. The
        // peripheral battery is a fact about the mouse, not about the monitor,
        // and this repo has already had to stop it warning once per bar. The
        // keyboard layout is one layout for the whole session and hides itself
        // below two of them anyway. Neither is a reading a first bar wants
        // either, so neither needs the trade the island needed.
        //
        // NOBODY WITH AN EXISTING CONFIG SEES ANY OF THIS. A seed is read only
        // by a bar that has never had a switch touched on it; what a monitor
        // was already showing was written out per monitor the first time the
        // per-bar shape loaded, and stays whatever it was.
        barWidgets: ({
            logo: true,
            activeWindow: true,
            island: true,
            tray: true,
            battery: false,
            keyboardLayout: false,
            clock: true,
            // ON, and by the same test the two above it pass. It is a DOOR and
            // not a reading: with the history no longer a tab of the island's
            // dashboard, the bell is the only PERMANENT pointer-reachable way
            // into it -- the do-not-disturb badge is the other one and it comes
            // and goes with the mute. A second copy on a second screen repeats
            // a way in rather than a sentence about the desktop, which is
            // exactly the trade the tray and the settings button already make.
            notifications: true,
            // ON, and by the same test as the gear beside it. Another door: it
            // says how far behind this machine is, and it is the only
            // pointer-reachable way to the page that explains it. A second
            // monitor repeating the number costs one glyph; a monitor whose
            // bar has the gear but not the flag would hide the one thing that
            // is meant to be unmissable, on the screen somebody happens to be
            // looking at.
            updates: true,
            settingsButton: true
        })
    })

    // Where the cross-application state files live. Not statePath(): that
    // hashes the entry point into the directory name, and a script run from a
    // terminal has no way to compute the same hash. See the long note at the
    // bottom of this file.
    readonly property string stateDir: Quickshell.env("XDG_STATE_HOME") || `${Quickshell.env("HOME")}/.local/state`

    // Same idea for the caches wallpaper-switch writes. Kept beside stateDir
    // rather than spelled out where it is used, for the same reason: a script
    // and this shell have to agree on the path or neither finds the other's
    // files.
    readonly property string cacheDir: Quickshell.env("XDG_CACHE_HOME") || `${Quickshell.env("HOME")}/.cache`

    // ---------------- Is this a laptop ----------------
    //
    // ONE ANSWER, GIVEN ONCE PER MACHINE, and the only thing in this file that
    // is about hardware rather than taste. These dotfiles are shared between a
    // desktop and a laptop, and the two things that differ most are a battery
    // and a backlight -- so install.sh asks, `laptop-modules` writes the
    // answer, and the two widgets read it here.
    //
    // OFF WHEN THE FILE IS ABSENT, which is every machine that has never been
    // asked. A bar that grows a battery indicator on a desktop is worse than
    // one that never had it: the number would be wrong and there would be
    // nothing to check it against.
    //
    // It is not the only gate. Both widgets ALSO hide themselves when the
    // hardware is not reported -- see their headers. This flag is the
    // intention; that is the check that the intention is possible.
    // TWO KEYS, because they are two widgets in two places and somebody may
    // want one without the other. install.sh sets both together -- at that
    // moment it is asking one question -- and the settings window then treats
    // them apart, which is what the rows in it are for.
    property bool laptopBattery: false
    property bool laptopBrightness: false

    function setLaptopModule(key: string, on: bool): void {
        if (key === "battery")
            root.laptopBattery = on;
        else
            root.laptopBrightness = on;

        Quickshell.execDetached(["laptop-modules", key, on ? "on" : "off"]);
    }

    FileView {
        id: laptopFile

        path: `${root.stateDir}/laptop-modules`
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.adoptLaptopModules()
        onLoadFailed: {
            root.laptopBattery = false;
            root.laptopBrightness = false;
        }
    }

    // Tab-separated, one key per line, the same shape desktop-tweaks uses.
    function adoptLaptopModules(): void {
        const parsed = ({});

        for (const line of (laptopFile.text() || "").split("\n")) {
            const at = line.indexOf("\t");
            if (at < 0)
                continue;
            parsed[line.slice(0, at)] = line.slice(at + 1).trim();
        }

        root.laptopBattery = parsed["battery"] === "1";
        root.laptopBrightness = parsed["brightness"] === "1";
    }

    // ---------------- Appearance ----------------

    // The transparency of the whole desktop, not just of this shell: the bar
    // and everything sharing its glass, kitty, Zen's sidebar, and the windows
    // whose alpha Hyprland provides.
    //
    // IT IS NOT STORED IN THE JSON BELOW, and it is the only option here that
    // is not. Four programs need to read this value and only one of them is
    // the shell, so the store is a file all four can reach --
    // ~/.local/state/desktop-opacity, one number, no hash in the path (see
    // the note further down about statePath) and no JSON to parse from Lua.
    //
    // The `desktop-opacity` script is the only writer. This property is a
    // read of what it wrote, so a value set from a terminal moves the bar as
    // surely as the settings window does.
    //
    // Read by Theme.glass(). A fraction here, a percentage in the settings
    // window: 85 is a number a person can hold, 0.85 is one they translate.
    property real opacity: root.defaults.opacity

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

        path: `${root.stateDir}/desktop-opacity`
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
    property int fontSize: root.defaults.fontSize
    property string fontFamily: root.defaults.fontFamily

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

        path: `${root.stateDir}/desktop-font`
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

    // ---------------- The colour scheme ------------------------------------
    //
    // ONE SETTING, ONE STORE, AND IT IS NOT KEPT HERE. The rule is the one
    // WallpaperPage.qml's header states: a value that already has an owner
    // outside the shell must not get a copy in this file, or the two disagree
    // the first time it is changed from somewhere else. `desktop-scheme` is
    // that owner -- it writes ~/.local/state/desktop-scheme and it is what a
    // keybind, a terminal and a theme all go through -- so `scheme` below is a
    // READ of its file and `setScheme` is a PUSH into its script. Nothing here
    // is declared on the JsonAdapter.
    //
    // WHAT IT IS. The scheme is the BASE: surfaces, text, the sixteen ANSI
    // slots every terminal in the session inherits. The ACCENTS are the
    // wallpaper's and are not a setting -- there were briefly two more sources
    // and a colour field beside them, and the note above `accent_args` in
    // bin/desktop-scheme is where their removal is argued.
    //
    // The default repeated here is the script's own (`DEFAULT_SCHEME` in
    // bin/desktop-scheme). A fresh machine has no state file at all, and both
    // sides have to answer the same thing about it.
    readonly property string schemeDefault: "tokyo-night"

    // A READING AND NOT A PREDICTION. It follows the state file, which
    // `desktop-scheme set` writes once it has accepted the name -- so it does
    // not move for a name the script refused, which is the case where being
    // right matters. Same rule, and the same wording, as `currentPath` in
    // WallpaperPage.qml: moving it on the click would be quicker and would be
    // a lie exactly when the truth is worth having.
    property string scheme: root.schemeDefault

    // WHICH SCHEME IS BEING APPLIED RIGHT NOW, or "" when none is. Applying one
    // ends in `wallpaper-switch reapply` -- a full matugen render over fourteen
    // files, plus the applications that have to be signalled afterwards -- so
    // there is a second or more between the click and the desktop changing, and
    // the settings window has to be able to say so on the row that was clicked.
    //
    // BOUND TO THE PROCESS AND NEVER TO A TIMER. What ends the wait is the
    // script exiting, whatever it took: the render may get slower or faster,
    // and a duration guessed here would either free the rows early or hold them
    // after the work was done. A crash or a `die` ends it too, which is what
    // keeps the picker from staying stuck on a scheme that failed.
    readonly property string schemeApplying: schemeApply.running
        ? root.schemeRequested : ""

    // What was asked for. Only meaningful while `schemeApply` is running, which
    // is why `schemeApplying` above is what the rest of the shell reads.
    property string schemeRequested: ""

    // NO "IT IS ALREADY THAT ONE" GUARD, deliberately. `desktop-scheme set`
    // writes two keys -- what renders and what the PERSON chose -- and the
    // second one is the answer a theme's `unpin` comes back to, so picking the
    // scheme already in effect is a real thing to record. The script is what
    // decides whether anything needs re-rendering, and it already declines when
    // nothing moved.
    //
    // THE ONE GUARD THERE IS refuses a second apply while the first is still
    // running. Two of these overlapping are two matugen renders writing the
    // same fourteen files, and the one that finishes last wins -- which need
    // not be the one the person asked for second. The settings window stops
    // the click before it gets here; this is the backstop for every other
    // caller, and the reason it can exist at all is that the push is a Process
    // rather than an `execDetached`. WallpaperPage.qml makes the same trade for
    // the same reason at its `picker`.
    function setScheme(name: string): void {
        if (name === "" || schemeApply.running)
            return;

        root.schemeRequested = name;
        schemeApply.command = ["desktop-scheme", "set", name];
        schemeApply.running = true;
    }

    // ---------------- And the two a THEME goes through ----------------
    //
    // A THEME CAN NAME A SCHEME AND THE WHOLE DESKTOP THEN WEARS IT, which is
    // what `"palette": { "source": "pinned", "scheme": "gruvbox-dark" }` in a
    // manifest means. Theme.qml is what reads that declaration and what decides
    // when a theme has been entered or left; these two are the push, and they
    // are here rather than there for the reason the section above gives -- this
    // file is the shell's one seam into `desktop-scheme`, so there is one place
    // that spawns it and one place to look when it did not run.
    //
    // WHY THEY ARE NOT `setScheme` WITH A FLAG. The three commands mean
    // different things to the store the script keeps: `set` writes what renders
    // AND what the person chose, `pin` writes only the first, `unpin` copies the
    // second back over the first. A person picking Gruvbox and a theme bringing
    // Gruvbox with it are not the same event, and the difference between them is
    // the whole of what makes leaving a theme give the desktop back.
    //
    // THE SAME PROCESS AND THE SAME GUARD as `setScheme`, deliberately. Each of
    // these ends in `wallpaper-switch reapply`, so two of them overlapping are
    // two matugen renders writing the same fourteen files and the one that
    // finishes last wins. The cost of the guard is that a theme changed during a
    // render that is already running does not pin at all -- the desktop then
    // wears the scheme it had, until the theme is entered again or a scheme is
    // picked. A queue behind this would be a second mechanism for a window of
    // about a second, and nothing has asked for one.
    function pinScheme(name: string): void {
        if (name === "" || schemeApply.running)
            return;

        root.schemeRequested = name;
        schemeApply.command = ["desktop-scheme", "pin", name];
        schemeApply.running = true;
    }

    function unpinScheme(): void {
        if (schemeApply.running)
            return;

        // NOTHING IS NAMED AS APPLYING, and that is the honest answer rather
        // than a missing one. What an unpin restores is `chosen`, which lives in
        // the script's store; this file does not read that key and guessing at
        // it would put a row of the scheme picker into its "applying" state on
        // the strength of a prediction. The same rule as `currentPath` in
        // WallpaperPage.qml: quicker, and a lie in exactly the case where the
        // truth is worth having. `scheme` still follows the store, so the row
        // that ends up marked as current is the one the script actually landed
        // on.
        root.schemeRequested = "";
        schemeApply.command = ["desktop-scheme", "unpin"];
        schemeApply.running = true;
    }

    // Deliberately no onExited handler. `scheme` above follows the state file,
    // which the script has already written by the time it returns, and the
    // failure case is a file that never changed rather than one to read again.
    Process {
        id: schemeApply
    }

    FileView {
        id: schemeFile

        path: `${root.stateDir}/desktop-scheme`
        watchChanges: true
        // Absent until the script has run once, which is not an error: the
        // properties already hold the same defaults the script does.
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.adoptScheme()
    }

    // The same tab-separated store `adoptTweaks` reads, and parsed the same
    // way. A value is NOT validated against the list of schemes on disk: this
    // file is what the script wrote, the script already refused a name it had
    // no file for, and a shell that second-guessed it would be a settings
    // window disagreeing with the terminal about what is on screen.
    //
    // NOTHING IS HELD BACK WHILE A PUSH IS IN FLIGHT ANY MORE. There used to be
    // an early return here for exactly that, and it was there to defend an
    // optimistic value: `setScheme` wrote `scheme` on the click and this would
    // otherwise have overwritten it with the store the script had not reached
    // yet. There is no such value now -- the click starts a process and nothing
    // else -- so the newest thing on disk is always the better answer, and a
    // reader that declined to take it would be the settings window arguing with
    // the file it is showing.
    function adoptScheme(): void {
        const parsed = ({});

        for (const line of (schemeFile.text() || "").split("\n")) {
            const at = line.indexOf("\t");
            if (at < 0)
                continue;

            parsed[line.slice(0, at)] = line.slice(at + 1).trim();
        }

        root.scheme = parsed["scheme"] || root.schemeDefault;
    }

    // ---------------- What the compositor is told ----------------
    //
    // NOT Theme CONSTANTS, and this is the clearest case on the page for why
    // some appearance settings cannot be: none of these is drawn by the
    // shell. The compositor puts the border, the gaps and the rounded corners
    // on every window on the machine, including all the ones this shell knows
    // nothing about, and it owns the pointer and the mouse. The shell only
    // reads them so the settings window has something to show.
    //
    // ONE FILE AND ONE SCRIPT FOR ALL OF THEM, AND FOR EVERY COMPOSITOR. That
    // is two changes from how the border alone used to work. It had its own
    // state file, its own script and its own reader function in hyprland.lua --
    // three new pieces for every value, and the moment gaps, rounding,
    // sensitivity and the cursor followed, that was thirty. And a second
    // compositor would have doubled whatever was left. `desktop-tweak` owns the
    // lot: one tab-separated file here, and one generated override file per
    // flavor (tweaks.lua for Hyprland, tweaks.kdl for niri) written from it.
    //
    // WHICH IS WHY NOTHING IN THIS SECTION BRANCHES ON THE COMPOSITOR. The
    // values mean the same thing on both -- the script is where the spelling
    // differs -- and the page that shows them asks `Compositor.can("inputConfig")`
    // rather than which one is running.
    //
    // Parsed rather than aliased, because the file is a small table and QML
    // has no reader for one. The defaults repeated below are the script's own
    // -- the two have to agree, and the script is the copy that gets to
    // refuse a value.
    property var tweaks: ({})

    readonly property int gapsIn: root.tweakInt("gaps-in", 5)
    readonly property int gapsOut: root.tweakInt("gaps-out", 20)
    readonly property int rounding: root.tweakInt("rounding", 10)
    readonly property int borderSize: root.tweakInt("border", root.defaults.borderSize)
    // In HUNDREDTHS of Hyprland's -1.0..1.0, the same units the script keeps
    // them in: bash has no floating point, and a settings window that had to
    // agree with it about rounding would be one more place to disagree.
    readonly property int sensitivity: root.tweakInt("sensitivity", 0)
    readonly property string accel: root.tweaks["accel"] ?? "adaptive"
    readonly property bool naturalScroll: (root.tweaks["natural-scroll"] ?? "0") === "1"
    readonly property int repeatRate: root.tweakInt("repeat-rate", 25)
    readonly property int repeatDelay: root.tweakInt("repeat-delay", 600)
    // Empty means "whatever the system already has". There is no sensible
    // default to invent: the theme in use came from the distribution.
    readonly property string cursorTheme: root.tweaks["cursor-theme"] ?? ""
    readonly property int cursorSize: root.tweakInt("cursor-size", 24)
    // ON when nothing says otherwise, which is the opposite default to
    // naturalScroll above and deliberate: the machine this repository
    // describes installs a pack of themes built from the same Material 3
    // roles the shell paints with, and leaving them unused until somebody
    // finds the switch is a worse first impression than the pointer simply
    // matching. The fallback has to agree with desktop-tweak's own default
    // for the key, or the switch shows one thing and the script does another.
    readonly property bool cursorAuto: (root.tweaks["cursor-auto"] ?? "1") === "1"

    // ---------------- Push to talk ----------------
    //
    // IN THE TWEAK STORE AND NOT IN config.json, although the switch that
    // flips it is a settings row like any other. The value is not the shell's
    // to keep: what it means is a pair of KEYBINDS in the compositor, written
    // by desktop-tweak into the generated override file, and the shell is only
    // the thing those binds call. A copy here would be a second answer to
    // "is push-to-talk on" that nothing keeps in step with the binds.
    //
    // OFF unless the store says otherwise, and the fallback has to agree with
    // desktop-tweak's own default for the key -- see cursorAuto above for why
    // that agreement is load-bearing. Off is also the only safe default: on
    // means the microphone is closed, and a machine that came up muted without
    // anyone asking is a machine whose microphone looks broken.
    readonly property bool pushToTalk: (root.tweaks["ptt"] ?? "0") === "1"

    // The keysym the binds are written on: "backslash", "F13", or "code:NN"
    // for a key xkb has no name for. Shown verbatim in the settings window
    // rather than prettied up, because it is literally what goes into the
    // bind -- a row that said "\" while the file said something else would be
    // the harder of the two to debug.
    readonly property string pushToTalkKey: root.tweaks["ptt-key"] ?? "backslash"

    // ---------------- Keyboard layouts ----------------
    //
    // THE LIST IS THE STATE AND THE FIRST ENTRY IS THE ACTIVE LAYOUT. There is
    // no index kept here: on Hyprland switching rotates the cycle, so
    // "us,latam" becomes "latam,us" and back. The argument for that shape is in
    // desktop-tweak's header -- the short version is that Hyprland's own
    // active-layout index is session-only and is reset by anything that
    // re-applies the input block, including changing the mouse speed on the
    // same settings page. On niri the compositor keeps the index and the list
    // stays put, which is what keyboardLayoutIndex below is about.
    //
    // Either way this is the whole truth about WHICH LAYOUTS EXIST, and both
    // the bar's indicator and the settings page read it from here.
    readonly property var keyboardLayouts: (root.tweaks["layouts"] ?? "us")
        .split(",").map(code => code.trim()).filter(code => code !== "")

    // WHICH OF THEM IS ACTIVE, and the answer comes from two different places
    // because the two compositors keep it in two different ones.
    //
    // Hyprland's own index is session-only and is thrown away by anything that
    // re-applies the input block -- including changing the mouse speed on the
    // same settings page -- so nothing outside the compositor can trust it. The
    // list is rotated instead and the FIRST entry is the active one, which is
    // the whole argument in desktop-tweak's header.
    //
    // niri publishes the index and keeps it: `niri msg -j keyboard-layouts`
    // answers with the names and which one is current, and the shell watches
    // that live. So there the list stays in the order it was written and the
    // index says where in it we are -- no rotation, and the pill cannot drift
    // from what the keyboard is doing because it is reading the keyboard.
    readonly property int keyboardLayoutIndex: {
        if (!Compositor.can("keyboardLayout"))
            return 0;
        const i = Compositor.keyboardLayouts.currentIndex ?? 0;
        // Guarded: the compositor's list and this one come from different
        // places and a config edit can leave them disagreeing for an instant.
        return i < root.keyboardLayouts.length ? i : 0;
    }

    readonly property string keyboardLayout:
        root.keyboardLayouts[root.keyboardLayoutIndex] ?? "us"

    // Four, and it is xkb's limit rather than a choice: a keymap has four
    // groups and a fifth layout is parsed, accepted and then never reached.
    // The script refuses it; this is the copy the settings window uses to stop
    // offering what would be refused.
    readonly property int keyboardLayoutMax: 4

    // Change WHICH layouts exist, keeping the order given -- the first one
    // becomes the active one. Debounced through setTweak like every other
    // value on that page.
    function setKeyboardLayouts(codes: var): void {
        root.setTweak("layouts", codes.join(","));
    }

    // Change which of them is active, and step the cycle. Both go through the
    // script rather than rotating the array here, and that is deliberate:
    // SUPER + K runs the same command, and one implementation of "rotate" is
    // what keeps the keybind and the window from disagreeing about the order.
    // The new value comes back through the file watcher below.
    function useKeyboardLayout(code: string): void {
        Quickshell.execDetached(["desktop-tweak", "layout", code]);
    }

    // STEPPING IT GOES TO WHOEVER OWNS THE ANSWER. Where the compositor keeps a
    // readable index, ask the compositor to move it -- rotating the stored list
    // there would fight the index and the two would disagree. Where it does
    // not, the script rotates the list, which is the only place the answer can
    // live. SUPER + K runs the same code path either way, so the keybind and
    // the settings window cannot drift apart.
    function cycleKeyboardLayout(): void {
        if (Compositor.can("keyboardLayout"))
            Compositor.switchKeyboardLayout();
        else
            Quickshell.execDetached(["desktop-tweak", "layout", "next"]);
    }

    // ---------------- What the layout codes mean ----------------
    //
    // `latam` is what the compositor takes and "Spanish (Latin American)" is
    // what a person is looking for, so the settings list needs both. Ninety-
    // nine of them, read out of xkb's own rules file by the script.
    //
    // LOADED ON DEMAND AND ONCE. Nothing at startup needs it -- the bar shows
    // the code -- so the process runs the first time something asks: opening
    // the Input page, or hovering the pill for its tooltip. Both call
    // ensureLayoutNames(); whichever gets there first pays for it.
    property var layoutNames: ({})

    function ensureLayoutNames(): void {
        if (!layoutNamesProcess.running && Object.keys(root.layoutNames).length === 0)
            layoutNamesProcess.running = true;
    }

    // The English name for a code, or the code itself. Falling back to the
    // code is not a placeholder: before the table has loaded, and on a system
    // whose rules file is missing, the code is a true answer and "Unknown" is
    // not.
    function layoutName(code: string): string {
        return root.layoutNames[code] ?? code;
    }

    Process {
        id: layoutNamesProcess

        command: ["desktop-tweak", "layouts"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = ({});

                for (const line of (text || "").split("\n")) {
                    const at = line.indexOf("\t");
                    if (at < 0)
                        continue;
                    parsed[line.slice(0, at)] = line.slice(at + 1).trim();
                }

                root.layoutNames = parsed;
            }
        }
    }

    function tweakInt(key: string, fallback: int): int {
        const parsed = parseInt(root.tweaks[key]);
        return isNaN(parsed) ? fallback : parsed;
    }

    // The map moves at once and the script is called when the value settles,
    // for the reason setOpacity gives: a stepper repeats sixteen times a
    // second while held, and each one would otherwise be a process and a
    // round trip to the compositor.
    //
    // KEYED, so two different rows changed inside the same 150ms each get
    // their own call rather than one of them being lost.
    property var pendingTweaks: ({})

    function setTweak(key: string, value: var): void {
        const next = Object.assign({}, root.tweaks);
        next[key] = String(value);
        root.tweaks = next;

        const pending = Object.assign({}, root.pendingTweaks);
        pending[key] = String(value);
        root.pendingTweaks = pending;

        tweakPushTimer.restart();
    }

    Timer {
        id: tweakPushTimer

        interval: 150
        onTriggered: {
            for (const key in root.pendingTweaks)
                Quickshell.execDetached(["desktop-tweak", "set", key, root.pendingTweaks[key]]);

            root.pendingTweaks = ({});
        }
    }

    FileView {
        id: tweaksFile

        path: `${root.stateDir}/desktop-tweaks`
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.adoptTweaks()
    }

    // WHAT IS PENDING WINS, KEY BY KEY -- it does not skip the whole file.
    // This used to return early while the push timer was running, which was
    // right when the settings window was the only writer: the file could only
    // be a moment behind our own values. It stopped being right when the
    // layout arrived, because `desktop-tweak layout next` writes the file
    // WITHOUT going through the timer, and a rotation landing inside the
    // 150ms after some other row was touched was thrown away -- the bar kept
    // showing the old layout until something else happened to change.
    //
    // Overlaying the pending keys keeps the original guarantee (a stepper
    // being held does not fight the file it is writing) without discarding
    // everything else the file has to say.
    function adoptTweaks(): void {
        const parsed = ({});

        for (const line of (tweaksFile.text() || "").split("\n")) {
            if (line.trim() === "")
                continue;

            // One tab, and split on the FIRST one only: a cursor theme name
            // is free text and nothing stops it containing another.
            const at = line.indexOf("\t");
            if (at < 0)
                continue;

            parsed[line.slice(0, at)] = line.slice(at + 1);
        }

        for (const key in root.pendingTweaks)
            parsed[key] = root.pendingTweaks[key];

        root.tweaks = parsed;
    }

    // ---------------- The wallpaper collection ----------------
    //
    // ONE READER FOR TWO VIEWS. The carousel lists this folder and the
    // settings page counts it, and back when the second view was a grid of its
    // own they each carried their own `~/Pictures/wallpapers`. Pointing the
    // collection somewhere else moved one of them and not the other, which is
    // the worst outcome available: not a setting that fails, a setting that
    // half works.
    //
    // NOT $WALLPAPER_DIR, which `wallpaper-switch` also honours. That
    // variable is a per-invocation override -- run the script once against
    // some other folder -- and a process inherits its environment at launch,
    // so a shell started before it was set would show a folder nothing else
    // on the desktop agrees with.
    readonly property string wallpaperDirDefault: `${Quickshell.env("HOME")}/Pictures/wallpapers`

    property string wallpaperDir: root.wallpaperDirDefault

    FileView {
        id: wallpaperDirFile

        path: `${root.stateDir}/wallpaper-dir`
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            const value = (text() || "").trim();
            root.wallpaperDir = value !== "" ? value : root.wallpaperDirDefault;
        }
    }

    // WHICH ONE IS UP. wallpaper-switch writes this file and every view that
    // marks the current wallpaper reads it, through here, so there is one
    // spelling of the path on this side. It was four, and one of them followed
    // $XDG_CACHE_HOME while the other three and the script did not.
    readonly property string wallpaperCurrentPath: `${root.cacheDir}/wallpaper-current`

    // ---------------- What a wallpaper can be ----------------
    //
    // Here for the same reason wallpaperDir is: the two views each had their
    // own copy of five extensions, so adding videos would have been two lists
    // to keep in step and one of them eventually not being.
    //
    // The stills include gif on purpose. awww animates a GIF by itself, so it
    // is a moving wallpaper that still goes down the image path and keeps the
    // transitions; only real video needs the other backend.
    //
    // The remaining copy of this list is in wallpaper-switch, which cannot ask
    // a running shell what it accepts. Change one, change the other.
    readonly property var wallpaperStillExtensions: ["jpg", "jpeg", "png", "webp", "bmp", "gif"]
    readonly property var wallpaperVideoExtensions: ["mp4", "webm", "mkv"]

    // Ready to hand to a FolderListModel.
    readonly property var wallpaperNameFilters: [...root.wallpaperStillExtensions, ...root.wallpaperVideoExtensions].map(e => `*.${e}`)

    function isWallpaperVideo(path: string): bool {
        const dot = path.lastIndexOf(".");
        if (dot < 0)
            return false;

        return root.wallpaperVideoExtensions.includes(path.slice(dot + 1).toLowerCase());
    }

    // What to point an Image at for a given wallpaper, which is NEVER the
    // wallpaper itself.
    //
    // A VIDEO HAS NOTHING AN IMAGE CAN DECODE, so wallpaper-switch extracts a
    // frame per video and this reproduces the name it files it under: the
    // source path with its slashes flattened, which is what keeps two
    // `loop.mp4` in different subfolders apart.
    //
    // A STILL IS SKIPPED FOR A DIFFERENT REASON, and it is the one that costs.
    // The collection is 4K and about half of it is PNG, which has no scaled
    // decoding: asked for a card-sized thumbnail of one, Qt decodes all 8.3
    // million pixels and throws most of them away -- measured at 170 to 220 ms
    // and some 35 MB, every time a card slides into the carousel's fan. The
    // script keeps a 960 px JPEG of each one, which is about 5 ms.
    //
    // THE FILE MAY NOT BE THERE YET, on a collection the script has not been
    // over. The caller is expected to fall back to the wallpaper itself when
    // the Image reports an error -- see the carousel -- because a missing
    // thumbnail should be slow, not blank.
    function wallpaperThumb(path: string): string {
        const flat = path.replace(/^\//, "").replace(/\//g, "_");

        if (root.isWallpaperVideo(path))
            return `${root.cacheDir}/wallpaper-frames/${flat}.png`;

        return `${root.cacheDir}/wallpaper-thumbs/${flat}.jpg`;
    }

    // The wallpaper itself as a URL, for that fallback. Encoded segment by
    // segment for the reason the two below are.
    function wallpaperFullUrl(path: string): string {
        return `file://${path.split("/").map(encodeURIComponent).join("/")}`;
    }

    // The same thing as a URL, which is what an Image actually wants.
    //
    // Encoded segment by segment rather than pasted behind `file://`. These
    // names come off the internet -- "sunset (4k) #2.mp4" is an ordinary thing
    // to download -- and a raw `#` in a URL starts a fragment, so the Image
    // would look for a file whose name stops at the hash. Splitting on the
    // separator first is what keeps the slashes as slashes.
    function wallpaperThumbUrl(path: string): string {
        return `file://${root.wallpaperThumb(path).split("/").map(encodeURIComponent).join("/")}`;
    }

    // ---------------- The preview frames of a video ----------------
    //
    // WHAT THE CAROUSEL ACTUALLY SHOWS ON EVERY CARD THAT IS ON SCREEN: a run
    // of numbered JPEGs that it flips through on a timer, 001.jpg upwards,
    // built by wallpaper-switch beside the still frames.
    //
    // NOT A VIDEO, AND NOT BECAUSE OF THE DECODING. This cache used to hold a
    // 960x540 clip per wallpaper and the carousel played it with a QtMultimedia
    // MediaPlayer. Measured on this machine -- an RTX 5070, where
    // qt6-multimedia-ffmpeg decodes through NVDEC -- a player costs the same
    // whatever you feed it: 9.8% of a core for a 960x540 24 fps clip and 9.9%
    // for a 480x270 15 fps one. The bill is a CUDA context, not pixels, and
    // BUILDING or DESTROYING one costs 250 to 466 ms with a third of that on
    // the GUI thread. Stepping through the fan did exactly that, once per step.
    // Flipping an Image through JPEGs costs the same at rest and nothing at all
    // to start or stop. The carousel's own header carries the full table.
    //
    // A DIRECTORY, so the frames of one wallpaper are one thing to sweep and
    // one thing to publish atomically. Named the way the still frame is -- the
    // source path with its slashes flattened -- which is what keeps two
    // `loop.mp4` in different subfolders apart. This reproduces the name rather
    // than asking the script, for the reason the thumb path already does: a
    // running shell cannot ask a script where it filed something without
    // spawning it.
    //
    // HOW MANY FRAMES IS NOT STATED HERE, deliberately. It depends on the
    // video -- a clip shorter than WALLPAPER_PREVIEW_SECONDS yields fewer --
    // and on knobs that live in the script and can be overridden per run. A
    // constant in this file would be a second place for that number to be, and
    // the two would disagree the first time anyone touched either. The carousel
    // finds the end by asking for one frame past the last one that loaded; see
    // its `frameCount` there.
    //
    // NOT DEFINED FOR A STILL. A caller with an image has nothing to animate,
    // and an empty string is the answer that makes that obvious at the call
    // site instead of handing back a path that will never exist.
    function wallpaperPreview(path: string): string {
        if (!root.isWallpaperVideo(path))
            return "";

        return `${root.cacheDir}/wallpaper-previews/${path.replace(/^\//, "").replace(/\//g, "_")}`;
    }

    // The same thing as a URL, encoded segment by segment. See the note on
    // wallpaperThumbUrl: "(live)-persona3.mp4" is a real name in this
    // collection and a raw "#" in one of them would cut the URL short.
    function wallpaperPreviewUrl(path: string): string {
        const preview = root.wallpaperPreview(path);
        if (preview === "")
            return "";

        return `file://${preview.split("/").map(encodeURIComponent).join("/")}`;
    }

    // HOW FAST THE CAROUSEL FLIPS THROUGH THEM, and the one number about this
    // cache that this file does have to state. It has to match
    // WALLPAPER_PREVIEW_FPS in wallpaper-switch, which is where the frames are
    // built and where the reasoning for 15 lives -- change one, change the
    // other. Unlike the frame count, a disagreement here is harmless: the loop
    // plays fast or slow and nothing else goes wrong, which is the whole reason
    // this one is allowed to be written down twice and the count is not.
    readonly property int wallpaperPreviewFps: 15

    // One frame inside that directory, given the directory's URL and a
    // 1-based frame number.
    //
    // TAKES THE URL AND NOT THE WALLPAPER PATH, which is the whole point of the
    // signature: this is called fifteen times a second while a card is playing,
    // and re-deriving and re-encoding the directory every time would be that
    // work fifteen times a second for an answer that never changes. The frame
    // number is digits, so nothing here needs encoding and the two can simply
    // be pasted together.
    //
    // Padded to three, which is `%03d` on the ffmpeg side. padStart leaves
    // anything longer alone, so a sequence past 999 frames still lines up.
    function wallpaperPreviewFrameUrl(dirUrl: string, frame: int): string {
        if (dirUrl === "")
            return "";

        return `${dirUrl}/${String(frame).padStart(3, "0")}.jpg`;
    }

    // Those files have to exist before anything asks for one, and the views
    // cannot each run the extraction: they would race over the same output
    // files the first time a folder is opened. So it runs once, here, and the
    // views ask for it rather than doing it.
    //
    // Cheap to repeat -- the script skips any wallpaper whose cached files are
    // already newer than it is -- which is what makes calling it on every
    // change acceptable rather than something that needs to be smart.
    property int wallpaperThumbsRevision: 0

    Process {
        id: wallpaperThumbsProcess

        // Builds ALL THREE caches in one pass -- a thumbnail for every
        // wallpaper, plus a still frame and a run of preview frames for every
        // video -- because they are named after the same file and go stale
        // together. See the mode's own note in the script.
        command: ["wallpaper-switch", "thumbs"]

        // The bump is what tells the views to look again. Until ffmpeg has
        // finished, a video's thumbnail and its preview frames do not exist,
        // and an Image pointed at a missing file does not retry on its own.
        onExited: root.wallpaperThumbsRevision++
    }

    // ON THE CONTENTS CHANGING, not only on the folder moving. That was the
    // first version and it left a video added to the collection showing an
    // empty rectangle for the rest of the session: the shell had already run
    // the extraction at startup, the file arrived afterwards, the Image asked
    // for a frame that did not exist yet, and nothing ever asked again.
    //
    // Guarded because both views call it and they see the same new file at
    // roughly the same moment. Re-entering a running extraction would restart
    // it and lose the work it had already done.
    function refreshWallpaperThumbs(): void {
        if (!wallpaperThumbsProcess.running)
            wallpaperThumbsProcess.running = true;
    }

    onWallpaperDirChanged: root.refreshWallpaperThumbs()

    Component.onCompleted: root.refreshWallpaperThumbs()

    // ---------------- How often the wallpaper rotates ----------------
    //
    // In MINUTES, and the file is written by `wallpaper-interval`, which owns
    // the systemd drop-in that actually changes the timer. Same shape as
    // everything else here: a flat file one script writes and this reads, so
    // a value set from a terminal moves the row in the settings window.
    //
    // The default repeats the one in wallpaper-rotate.timer. Two copies of a
    // number is a cost, and the alternative is worse -- parsing a systemd unit
    // from QML to find out what the shell should draw before the script has
    // ever run.
    readonly property int wallpaperIntervalDefault: 30

    property int wallpaperInterval: root.wallpaperIntervalDefault

    function setWallpaperInterval(minutes: int): void {
        root.wallpaperInterval = minutes;
        intervalPushTimer.restart();
    }

    Timer {
        id: intervalPushTimer

        // Longer than the 150ms the other steppers use: this one ends in a
        // systemd daemon-reload, which is heavier than writing a number to a
        // file, and nobody holds this stepper down looking for a specific
        // value the way they do with the opacity.
        interval: 300
        onTriggered: Quickshell.execDetached(["wallpaper-interval", String(root.wallpaperInterval)])
    }

    FileView {
        id: intervalFile

        path: `${root.stateDir}/wallpaper-interval`
        watchChanges: true
        // Absent until the interval has been changed once, which is the normal
        // state: the timer's own value is in force and the default above says
        // so.
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            if (intervalPushTimer.running)
                return;

            const parsed = parseInt(intervalFile.text());
            if (!isNaN(parsed) && parsed >= 5 && parsed <= 10080)
                root.wallpaperInterval = parsed;
        }
        onLoadFailed: root.wallpaperInterval = root.wallpaperIntervalDefault
    }

    // ---------------- Which theme draws the desktop ----------------
    //
    // THE NAME OF A DIRECTORY UNDER themes/, and that is the whole contract.
    // The shell loads its surfaces out of themes/<this>/ at runtime instead of
    // importing them, so this is the only setting that decides what the
    // desktop looks like rather than how it behaves. modules/Themes.qml is
    // what turns the name into paths, and what happens when it names nothing.
    //
    // THE DEFAULT IS THE ANSWER BEFORE THE FILE IS READ, and that matters more
    // here than anywhere else in this file. config.json is read
    // asynchronously; every other setting arrives late and moves a binding,
    // while this one decides which windows exist. Declaring "genesis" as the
    // adapter's default means the shell builds the shipped theme immediately
    // and rebuilds only for someone who has chosen a different one -- and a
    // config written before this key existed reads exactly as it always did.
    //
    // ON THE ADAPTER, WHERE THE SCHEME TWO SECTIONS UP IS NOT, and the rule
    // that separates them is WallpaperPage.qml's: a value that already has an
    // owner outside the shell must not get a copy in this file. `desktop-scheme`
    // is such an owner -- a keybind, a terminal and a theme all go through it
    // -- so `scheme` is a reading of its state file. Nothing owns the theme but
    // the shell. No script writes it, nothing else reads it, and the only thing
    // it decides is which QML this process loads; a state file for it would be
    // a file with exactly one writer and one reader, both of them here.
    //
    // WRITTEN BY ONE CLICK AND NOTHING ELSE. The picker on AppearancePage
    // assigns this directly, the way every other plain adapter value on that
    // side is assigned -- there is no setTheme() because there is nothing for
    // one to do. That is also what keeps it clear of the trap the saveTimer
    // section below sets out at length: one property, one write, one turn.
    property alias theme: adapter.theme

    // ---------------- Which monitor is which ----------------
    //
    // HOW A MONITOR IS NAMED IN THIS FILE, and it is not the connector. "DP-3"
    // is assigned by the kernel and moves between kernel versions -- this
    // machine's main panel was DP-4 a week ago -- so a setting written against
    // one silently applies to the wrong monitor after an update. The rest of
    // this desktop already solved that: hyprland.lua matches monitors by their
    // EDID description and desktop-monitors keys its records by the same string.
    //
    // This uses MODEL + SERIAL, which is that same description minus the
    // manufacturer. Not a second convention, a shorter spelling of the one
    // convention: Quickshell's ShellScreen exposes `model` and `serialNumber`
    // and no description, and the serial is what makes it unique -- it is the
    // one field that tells two identical monitors apart, which is the case the
    // connector name cannot survive either.
    //
    // Falls back to the connector when a screen reports neither, which happens
    // with virtual outputs and with a KVM in between. A key that is wrong after
    // a kernel update beats no key at all: the failure is a bar on the wrong
    // monitor, not a shell with no bar.
    function screenKey(screen: var): string {
        if (!screen)
            return "";

        const key = `${screen.model ?? ""} ${screen.serialNumber ?? ""}`.trim();
        return key || (screen.name ?? "");
    }

    // Which monitor the shell lives on -- the bar's default home, and the one
    // the launcher, the notifications, the power menu and the cheatsheet are
    // pinned to. Empty means Screens.qml chooses, see its header for the rule.
    property alias mainMonitor: adapter.mainMonitor

    // The monitors carrying a bar, as screenKey() strings. EMPTY MEANS THE MAIN
    // ONE ALONE, which is where the bar has always been and therefore what a
    // machine that has never opened this page must keep doing -- pulling this
    // change should not grow bars on screens nobody asked about. It is also not
    // "none": there is no state here that leaves a desktop with no bar at all.
    //
    // WHICH SCREENS THAT ACTUALLY MEANS is Screens.qml's answer and not this
    // file's, because resolving it needs to know which screen is the main one
    // and Screens is the singleton that decides that -- it already imports this
    // one, and the reverse would be a cycle. Config stores the choice; Screens
    // reads it. See Screens.barScreens and Screens.hasBar.
    property alias barMonitors: adapter.barMonitors

    function setBarOnScreen(key: string, on: bool, mainKey: string): void {
        // The empty list means "main only", so the first change has to spell
        // that out before it can add to it or take from it -- otherwise
        // switching the second monitor on would produce ["<second>"], which
        // reads as "and not the main one".
        const current = (root.barMonitors ?? []).length > 0 ? root.barMonitors.slice() : (mainKey ? [mainKey] : []);

        const at = current.indexOf(key);
        if (on && at < 0)
            current.push(key);
        else if (!on && at >= 0)
            current.splice(at, 1);

        root.barMonitors = current;
    }

    // Which monitor the instant replay buffer keeps, as a screenKey() string.
    //
    // EMPTY IS "NOBODY HAS SAID YET" AND NOT AN ANSWER OF ITS OWN. The
    // dashboard offers monitors and only monitors -- there is no "automatic"
    // to pick, because an automatic answer nobody gave and nobody could see is
    // the exact failure this setting was written to end. What empty gets you is
    // what the buffer did before it was a choice: the shell's own screen, so a
    // fresh clone and a single-monitor machine both record something sensible
    // without being asked. The first click writes a real monitor here and it
    // never goes back to empty on its own.
    //
    // A SEPARATE CHOICE FROM `mainMonitor` AND NOT AN ALIAS OF IT, because the
    // two answer different questions. The main monitor is where the shell
    // lives; this is what is worth keeping the last minute of, and the second
    // is a game on the big panel while the bar sits on the small one. Tying
    // them together would mean moving the bar to change what gets recorded.
    //
    // WHY THIS EXISTS AT ALL: the buffer was pointed at the shell's monitor
    // and nothing said which that was. The recorder resolves the connector
    // name once, when it starts, and the name it resolved is invisible from
    // the desk -- so a buffer that came up holding the wrong screen went on
    // holding it, and every clip saved from it was of the wrong screen. The
    // resolution now happens live and it is on the dashboard, next to the
    // switch. See ReplayState.monitor.
    property alias replayMonitor: adapter.replayMonitor

    // ---------------- Bar ----------------

    property alias use24Hour: adapter.use24Hour
    property alias showDate: adapter.showDate

    // ---------------- Which widgets each bar shows ----------------
    //
    // ONE COMPLETE SET PER MONITOR, WITH NO SHARED BASE ABOVE THEM. Every bar
    // is configured on its own: `barWidgetsByMonitor` maps a screenKey() to
    // the complete set of answers for that screen, and nothing a bar says can
    // move another one. A monitor with no entry shows `defaults.barWidgets`, the
    // seed at the top of this file, and gets an entry of its own the first
    // time a switch on it is touched.
    //
    // THIS REPLACES A BASE PLUS EXCEPTIONS, and the reasoning that shape had
    // is kept here rather than deleted, because it was not wrong -- it stopped
    // being what this desktop wanted. The old model had eight `barLogo`-style
    // switches saying what EVERY bar showed and a sparse `barOverrides` map
    // holding only where one monitor disagreed, per widget. What it bought was
    // real: plugging in a monitor gave you the bar you had already designed,
    // and changing your mind about the tray moved every bar that had never had
    // an opinion about trays.
    //
    // It was dropped because the price of that is a control nobody can read.
    // Inheritance meant every switch answered two questions at once -- what
    // this bar shows, and whether this bar has an opinion -- and the settings
    // page needed a scope selector saying which of the two you were editing
    // before any switch below it meant anything. On this machine, with one bar
    // switched on, "All" and "that monitor" did the same thing and the
    // selector was furniture. With two bars it was worse than furniture: the
    // switches looked identical whichever way it was pointed, and a change
    // landing on the wrong bar is invisible from a window that covers the
    // other screen.
    //
    // THE PAGE HAS A PICKER AGAIN AND THIS IS STILL TRUE, which is worth
    // spelling out here because the two controls look alike and only one of
    // them was the problem. BarPage.qml draws the switches ONCE and puts a
    // ChoiceRow above them naming which bar they are pointed at. That is not a
    // scope: there is no "All" in it, every option is a single screen key, and
    // nothing it can be set to writes to more than one entry in the map below.
    // What was unreadable about the old one was the model underneath -- a
    // switch that meant "what this bar shows" or "whether this bar has an
    // opinion" depending on where the selector was pointed -- and that model is
    // what this section replaced. The half of the complaint that survives is
    // that eight switches look the same whichever bar is selected, and the page
    // answers it rather than denying it; see its header.
    //
    // WHAT IS GIVEN UP, said plainly. There is no longer any way to change one
    // thing on every bar at once; with two bars that is two visits to the same
    // switch, and with four it is four. That is the trade accepted for a page
    // where every switch means exactly what it is next to.
    //
    // NOT EVERY WIDGET IS IN THE SET, and the ones missing are missing on
    // purpose. The workspaces and the power button have no switch: the first
    // is how you know where you are, and the last is the only pointer-reachable
    // way to end the session. A settings window that can hide the way out is a
    // settings window that can strand somebody.
    //
    // THE ISLAND USED TO BE ON THAT LIST and no longer is, because the argument
    // for it stopped holding when the bar could repeat. It was "this is how you
    // know what the desktop is doing", which is true of HAVING one and not of
    // having one per monitor -- a second copy narrating the same desktop
    // beside the first is noise. It is also not a way out of anywhere:
    // SUPER + D opens the dashboard whether or not the island is drawn, which
    // is the test the power button fails and this passes. It is now also the
    // clearest case for the seed starting a new bar without one.

    // The widget names, in bar order, derived from the seed rather than
    // written out beside it. One list and one set would be two places to add a
    // widget and one place to forget it; `Object.keys` on an object literal
    // hands them back in the order they were written, which is the order the
    // page draws them in.
    readonly property var barWidgets: Object.keys(root.defaults.barWidgets)

    // screenKey() -> { widget: bool }. A stored set is written whole and holds
    // every widget, so reading one needs no second lookup and a bar cannot end
    // up half-inheriting from something that no longer exists.
    //
    // A MONITOR IS WRITTEN IN LAZILY, on the first switch touched on it, and
    // not when it is connected. A screen seen once at somebody else's desk
    // should not leave a permanent record behind, and a bar nobody has
    // customised is better described by the seed -- which can improve -- than
    // by a frozen copy of what the seed said the day it was plugged in.
    property alias barWidgetsByMonitor: adapter.barWidgetsByMonitor

    // What a given bar actually shows. Per widget rather than per set, so a
    // widget added to the seed after a monitor was customised appears on that
    // monitor too, with the seed's answer, instead of being read as "off"
    // because the stored set predates it.
    function barWidget(key: string, widget: string): bool {
        const set = key ? root.barWidgetsByMonitor?.[key] : null;

        if (set && set[widget] !== undefined)
            return set[widget] === true;

        return root.defaults.barWidgets[widget] === true;
    }

    // The complete set for one bar: what is stored, over the seed for anything
    // it does not mention. Every value comes back a real bool, because this is
    // what gets written back and a `1` read out of a hand-edited file should
    // not survive a round trip.
    function barWidgetSet(key: string): var {
        const set = {};

        for (const widget of root.barWidgets)
            set[widget] = root.barWidget(key, widget);

        return set;
    }

    function setBarWidget(key: string, widget: string, on: bool): void {
        // No key is no bar. The old model read an empty key as "the base", and
        // there is no base any more -- silently writing under "" would build a
        // set nothing ever reads.
        if (!key)
            return;

        // Assigned whole rather than mutated in place, at both levels:
        // JsonAdapter watches the property, and writing through an object it
        // already holds changes the value without ever telling it to save. It
        // is also what makes the `visible:` bindings in Bar.qml re-run -- see
        // the note above Bar.widget().
        const next = Object.assign({}, root.barWidgetsByMonitor);
        const set = root.barWidgetSet(key);

        set[widget] = on;
        next[key] = set;

        root.barWidgetsByMonitor = next;
    }

    // Whether this bar is still showing the seed. Used by the settings page to
    // decide whether "reset" has anything to undo: a reset offered on a bar
    // that already matches is a button that does nothing, and one that has been
    // clicked once with no visible result is one nobody trusts again.
    function barIsDefault(key: string): bool {
        return root.barWidgets.every(widget => root.barWidget(key, widget) === (root.defaults.barWidgets[widget] === true));
    }

    // Back to the seed, by DELETING the entry rather than by writing a copy of
    // the seed into it. The two look identical on screen and are not the same
    // state: a deleted entry follows the seed from then on, a copy freezes
    // today's answer and would quietly stop matching the day a widget is added.
    function resetBar(key: string): void {
        if (!key || !root.barWidgetsByMonitor?.[key])
            return;

        const next = Object.assign({}, root.barWidgetsByMonitor);
        delete next[key];
        root.barWidgetsByMonitor = next;
    }

    // ---------------- Reading a config written before the split ----------------
    //
    // WHY THIS EXISTS: the old keys cannot be read through the adapter. A
    // JsonAdapter writes every property it declares, so leaving `barLogo` and
    // friends declared would keep them in the file forever, and removing them
    // -- which is the point -- means the next write drops them. So the old
    // shape is read once out of the file's raw TEXT, before any write, folded
    // into one complete set per monitor, and never looked at again.
    //
    // WHICH MONITORS GET AN ENTRY: every key the old file named, plus every
    // screen connected right now. The first is what it knew about; the second
    // is what somebody can see. Together they cover the case that has no key
    // anywhere in the file -- a single-monitor machine that customised its bar
    // and never opened the display page, whose `barMonitors` is empty because
    // empty meant "the main one".
    //
    // A monitor the old file did not name and that is not plugged in gets no
    // entry, and therefore the seed if its bar is ever switched on. That is the
    // one place the old and new models give different answers, and it is the
    // new behaviour rather than a loss: nothing was on screen to change.
    //
    // The map is written out rather than built from `"bar" + capitalise()`,
    // which is the same choice the old `barBase` switch statement made and for
    // a reason that still holds: a name assembled at runtime fails at runtime,
    // on one monitor, long after the rename that broke it.
    //
    // A WIDGET ADDED AFTER THE OLD MODEL DIED HAS NO ENTRY HERE, and cannot:
    // there was never a `barNotifications` for a file in the old shape to
    // carry. The fold below reads that as "the file says nothing", which lands
    // it on the same TRUE every unmentioned widget gets, and that is the right
    // answer -- an old config should come back with the bell on rather than
    // with a bar that quietly has no way into its own notification history.
    readonly property var legacyBarKeys: ({
        logo: "barLogo",
        activeWindow: "barActiveWindow",
        island: "barIsland",
        tray: "barTray",
        battery: "barBattery",
        keyboardLayout: "barKeyboardLayout",
        clock: "barClock",
        settingsButton: "barSettingsButton"
    })

    // The parsed old shape, held until it can be folded. It usually folds on
    // the first attempt; it is kept because the fold needs the screen list and
    // this singleton can, in principle, be built before the compositor has
    // named a single output -- at which point throwing the old settings away
    // because nothing was plugged in yet would be the worst possible moment.
    property var pendingBarMigration: null

    function migrateBarWidgets(stored: var): void {
        if (!stored || typeof stored !== "object")
            return;

        // Already in the new shape. Also the normal path on every reload after
        // the first write, and on every launch from then on.
        if (stored.barWidgetsByMonitor && Object.keys(stored.barWidgetsByMonitor).length > 0)
            return;

        const overrides = (stored.barOverrides && typeof stored.barOverrides === "object") ? stored.barOverrides : {};

        // The base the old model resolved against. A key the file does not
        // carry falls back to TRUE and not to the seed: true is what the old
        // defaults said, and reconstructing that model with this model's
        // answers would be reading the file wrong on purpose.
        const base = {};
        let legacy = Object.keys(overrides).length > 0;

        for (const widget of root.barWidgets) {
            // Guarded rather than `stored[root.legacyBarKeys[widget]]`, because
            // a widget with no legacy key would index the file by the STRING
            // "undefined" -- which reads as absent today and would read as a
            // value the day somebody hand-edits a key of that name in. See the
            // note on legacyBarKeys.
            const legacyKey = root.legacyBarKeys[widget];
            const value = legacyKey ? stored[legacyKey] : undefined;

            if (typeof value === "boolean") {
                base[widget] = value;
                legacy = true;
            } else {
                base[widget] = true;
            }
        }

        if (!legacy) {
            root.pendingBarMigration = null;
            return;
        }

        const keys = [];
        const add = key => {
            if (key && keys.indexOf(key) < 0)
                keys.push(key);
        };

        Object.keys(overrides).forEach(add);
        (Array.isArray(stored.barMonitors) ? stored.barMonitors : []).forEach(add);
        if (typeof stored.mainMonitor === "string")
            add(stored.mainMonitor);
        Quickshell.screens.forEach(screen => add(root.screenKey(screen)));

        // No key to write under yet. Keep the old shape and try again when a
        // screen appears; see pendingBarMigration.
        if (keys.length === 0) {
            root.pendingBarMigration = stored;
            return;
        }

        const next = {};

        for (const key of keys) {
            const over = (overrides[key] && typeof overrides[key] === "object") ? overrides[key] : {};
            const set = {};

            for (const widget of root.barWidgets)
                set[widget] = over[widget] !== undefined ? over[widget] === true : base[widget];

            next[key] = set;
        }

        root.pendingBarMigration = null;
        root.barWidgetsByMonitor = next;
    }

    Connections {
        target: Quickshell

        function onScreensChanged(): void {
            if (root.pendingBarMigration)
                root.migrateBarWidgets(root.pendingBarMigration);
        }
    }

    // ---------------- Notifications ----------------

    // HOW LONG A NOTIFICATION STAYS UP, one number per urgency: the spec
    // defines three (0 low, 1 normal, 2 critical) and each of them is a
    // different question, so each of them gets its own answer. Which one a
    // card reads, and why it is three rather than one, is at the top of
    // NotificationCard.qml.
    //
    // In SECONDS here, milliseconds at the point of use. The file is meant to
    // be readable by hand and 10 is; 10000 invites the mistake that already
    // happened once in NotificationCard, where a value in milliseconds was
    // multiplied by 1000 and every notification stayed up for half an hour.
    //
    // These are DEFAULTS, applied to senders that express no preference
    // (expireTimeout -1). One that asks for a specific timeout still gets it,
    // whatever its urgency.
    //
    // NORMAL KEEPS THE UNSUFFIXED NAME, which is the whole migration: it was
    // the only setting when there was only one, what it was set to was an
    // answer about ordinary notifications, and a config written then lands on
    // the setting it was written for. See the defaults at the top.
    property alias notificationTimeoutLow: adapter.notificationTimeoutLow
    property alias notificationTimeout: adapter.notificationTimeout
    property alias notificationTimeoutCritical: adapter.notificationTimeoutCritical

    // ---------------- Night light ----------------
    //
    // ONLY THE SCHEDULE, and not whether the filter is on. That lives in
    // ~/.local/state/night-light, written by the `night-light` script, for the
    // same reason the opacity does: hyprsunset and a terminal have to agree
    // with the shell about it. What is here is the part nothing outside this
    // process has any use for -- see the header of NightLight.qml.
    //
    // Minutes since midnight.
    property alias nightLightScheduled: adapter.nightLightScheduled
    property alias nightLightFrom: adapter.nightLightFrom
    property alias nightLightTo: adapter.nightLightTo

    // ---------------- Recording ----------------
    //
    // WHAT A CAPTURE OF THIS SCREEN LOOKS LIKE, for the two programs that make
    // one. Until the recording page existed, all of it was a literal in
    // modules/recorder: the buffer was 30 seconds at 60 fps, h264 in mp4 at 40
    // Mbit/s CBR with aac audio, and the microphone was one particular NZXT USB
    // mic named in full -- on any other machine that name resolves to nothing
    // and the preference silently falls back to default_input. None of it was
    // wrong; none of it was reachable either.
    //
    // TWO PREFIXES, AND THE SPLIT IS THE PROGRAM. `replay*` is the buffer's own
    // machinery -- whether it is armed, how long it keeps, which screen, where
    // it saves -- and only gpu-screen-recorder has any of that. `recording*` is
    // what a capture LOOKS like, and the buffer obeys all of it.
    //
    // A MANUAL RECORDING OBEYS TWO OF THE recording* VALUES, not six, and that
    // is a fact about wf-recorder rather than a gap to fill in later. It takes
    // the container, because the muxer follows the extension of -f; and it
    // takes desktop audio as a yes or no, because -a takes ONE device and
    // cannot merge a microphone into it the way gsr's `default_output|device:`
    // does. The codec names it wants are ffmpeg's -- libx264, h264_vaapi --
    // which are not the names gsr's --info prints, and mapping between them
    // would be a translation layer able to produce a recorder that refuses to
    // start for reasons neither program said. The recording page says as much
    // beside the controls.
    //
    // ALL OF IT IS A COMMAND-LINE FLAG, so none of it can change under a
    // running recorder: the buffer comes back when any of these move, and the
    // seconds it was holding are gone. See ReplayState.reapply().

    // Is the buffer meant to be armed? IT USED TO BE A FACT ABOUT THIS RUN OF
    // THE SHELL and it is now a setting, which is a change worth naming: armed
    // is still the resting state and the default is still true, but switching
    // it off used to last until the next reload -- and this config reloads
    // every time a .qml file is saved. A switch that comes back on by itself is
    // not a switch.
    property alias replayEnabled: adapter.replayEnabled

    // How many seconds the buffer keeps.
    //
    // 0 MEANS NOBODY HAS CHOSEN, exactly as an empty replayMonitor does, and it
    // is what makes the value below migratable: this setting used to live in
    // replay.json, a file of its own next to this one, written by ReplayState
    // through an adapter of its own. Two stores for one feature is one more
    // than the split at the top of this file describes, so it moved here -- and
    // a machine that had chosen 60 seconds would have been quietly reset to 30
    // by that move, which is exactly the kind of silent loss a settings page is
    // supposed to end. ReplayState reads the old file once and copies the
    // answer over when this is still 0. See the note on legacy in that file.
    property alias replaySeconds: adapter.replaySeconds

    // ram or disk. gsr's own default is ram, and ram is what a replay buffer is
    // for -- the cost is memory that scales with the length, which is the one
    // number the island and the settings page both show. disk is there for the
    // machine that would rather spend an SSD than 590 MB, and gsr's man page
    // says in those words that it "may reduce SSD lifespan".
    property alias replayStorage: adapter.replayStorage

    // Where clips land. Empty means ~/Videos/Replays, which is where they have
    // always landed; the same rule the two monitor settings above use, and for
    // the same reason -- a fresh clone should not need this page opened before
    // it can keep anything.
    property alias replayDirectory: adapter.replayDirectory

    // Where a manual recording lands. Empty means ~/Videos/recordings.
    property alias recordingDirectory: adapter.recordingDirectory

    // mp4 or mkv, AND IT IS A DECISION RATHER THAN A DETAIL on this machine.
    // DaVinci Resolve on Linux refuses MKV outright, so a recording made to be
    // edited has to be mp4 -- while mkv is the container that survives the
    // recorder being killed, because it does not need a header rewritten at the
    // end. mp4 stays the default: these clips are made to be sent to somebody
    // and to be cut, and the crash case is what SIGINT and gsr's own finalising
    // are for.
    property alias recordingContainer: adapter.recordingContainer

    // Frames per second the buffer captures at. The manual recorder is left to
    // follow the screen: wf-recorder's -r forces CONSTANT frame rate, which is
    // a different recording rather than the same one at a chosen rate.
    property alias recordingFramerate: adapter.recordingFramerate

    // The video codec, as gpu-screen-recorder spells it. EMPTY MEANS ITS OWN
    // `auto`, which is h264 -- and empty is the default because the honest
    // answer to "which codec" on a machine nobody has asked about is the one
    // the recorder picks for itself. What can be picked here is not a literal:
    // the recording page reads `gpu-screen-recorder --info` and offers the
    // section=video_codecs list that THIS card reports, because offering a
    // codec the GPU cannot do is how a buffer refuses to arm.
    property alias recordingCodec: adapter.recordingCodec

    // cbr, vbr or qp. CBR is what gsr's man page recommends for a replay buffer
    // and it is also what makes the memory cost predictable: a buffer is its
    // bitrate times its duration and nothing else, which is the number on the
    // island. In qp and vbr the size varies with what is on screen, so that
    // reading stops being a number and says so.
    property alias recordingBitrateMode: adapter.recordingBitrateMode

    // Kbit/s, and only CBR reads it. gsr's -q is overloaded: a number of kbit/s
    // in CBR, and one of four named presets in qp and vbr. Two settings rather
    // than one because they are two different values -- a page that stored
    // "40000" and sent it to a qp recorder would be sending a preset name that
    // does not exist.
    property alias recordingBitrate: adapter.recordingBitrate

    // medium, high, very_high or ultra: -q in qp and vbr. very_high is gsr's
    // own default.
    property alias recordingQuality: adapter.recordingQuality

    // Is the machine's own sound in the recording? Both programs obey this one.
    property alias recordingDesktopAudio: adapter.recordingDesktopAudio

    // Is the microphone in it? The buffer merges it into the desktop track --
    // gsr's `default_output|device:NAME` is ONE track containing both, because
    // two -a flags give a file with two audio tracks and most players play only
    // the first.
    property alias recordingMicrophone: adapter.recordingMicrophone

    // WHICH microphone, as PipeWire names the node. EMPTY IS "SYSTEM DEFAULT"
    // and it is not the same kind of empty as the monitor settings above: this
    // one is a real answer somebody can choose, and it means gsr's
    // `default_input` -- follow whatever the system currently calls the input.
    //
    // A NAME THAT IS NOT PRESENT IS THE DANGEROUS CASE, which is why the shell
    // resolves this against the live node list before it ever reaches a command
    // line: gpu-screen-recorder given an audio device that does not exist
    // REFUSES TO START AT ALL. Storing the name is still right -- it is what
    // survives the device being unplugged over lunch -- but it is a preference
    // and never a requirement. See ReplayState.microphone.
    property alias recordingMicrophoneDevice: adapter.recordingMicrophoneDevice

    // aac, opus or flac. AAC AND NOT THE mp4 DEFAULT OF opus, and the reason is
    // where these clips go: opus-in-mp4 is the combination some players and
    // some editors refuse, and a clip that will not open is worth more to fix
    // than the bitrate it saves. flac is lossless and large; it is offered
    // because gsr offers it, not because anything here wants it.
    property alias recordingAudioCodec: adapter.recordingAudioCodec

    // ---------------- Persistence ----------------
    //
    // Nearly the same lines as NotificationState's FileView, and for the same
    // reasons: watchChanges only EMITS fileChanged, so the reload is the
    // handler's job; the first run has no file to read, which onLoadFailed
    // turns into a write of the defaults rather than an error on every
    // launch. The one difference is that neither write happens in the handler
    // that asked for it -- see the note on saveTimer below, which is the
    // difference between a block of assignments landing and about half of it
    // landing.
    //
    // Editing the file by hand while the shell is up works and is picked up
    // immediately -- that is what watchChanges buys, and it is the fastest
    // way to try a value that has no row in the settings window yet.
    // HAS THE FILE BEEN READ YET? Nothing needed to know until the recorder
    // did, and what it needs it for is worth spelling out: the read is
    // asynchronous, so for the first turns of the shell's life every property
    // above reads its DEFAULT rather than what is on disk. A binding that only
    // paints is fine with that -- it repaints. A binding that SPAWNS A PROCESS
    // built out of these values is not: the buffer would arm at the defaults,
    // the real settings would land a moment later, and the recorder would be
    // torn down and rebuilt for nothing at every login.
    //
    // True after the first read either way, because a machine with no file yet
    // has read everything there is to read: onLoadFailed writes the defaults
    // and those defaults are already what the properties hold.
    property bool loaded: false

    // ---------------- Why the save is deferred ----------------
    //
    // A BLOCK OF ASSIGNMENTS USED TO LOSE ROUGHLY HALF OF ITSELF, and this
    // timer is the whole fix. Write two values in one synchronous turn and the
    // first is silently reverted, in memory and on disk; write thirty and
    // about fifteen come back. Five separate pieces of work ran into it from
    // unrelated directions before anybody chased it down -- it is what took
    // the About page's Restore defaults out -- so the mechanism is worth
    // writing out in full rather than being left as folklore about JsonAdapter
    // not seeing every write.
    //
    // IT IS NONE OF THE THREE THINGS IT LOOKS LIKE. Nothing coalesces
    // `adapterUpdated`: JsonAdapter::onPropertyChanged emits it synchronously,
    // inside the property write, so `onAdapterUpdated: writeAdapter()` used to
    // run in the middle of `adapter.showDate = false`. Nothing in the adapter
    // schedules its write-back. And FileView has no debounce of its own, which
    // is half of the problem rather than a missing feature.
    //
    // WHAT IT IS: FileView keeps two buffers. `writeData` holds the bytes
    // handed to the writer thread; `state.data` holds the last COMMITTED
    // bytes, and `FileView::data()` -- which is what the adapter deserialises
    // from -- returns the second. `writeAdapter()` serialises the live adapter
    // and calls `setData()`, which parks the bytes in `writeData` and starts
    // an async write, leaving `state.data` alone. The NEXT `writeAdapter()` in
    // the same turn finds that writer still in flight, so `saveAsync()` ->
    // `cancelAsync()` -> `waitForJob()` blocks on it and commits ITS payload
    // -- the previous generation -- into `state.data`. That emits
    // `dataChanged` synchronously, which deserialises the stale generation
    // back over the live properties, undoing whatever was assigned since.
    // `JsonAdapter::changesBlocked` is set for the whole deserialise, so the
    // clobber never re-emits `adapterUpdated`: nothing downstream hears it and
    // nothing is printed. The next serialisation then writes the reverted
    // value out, which is what turns a flicker into a loss.
    //
    // (Quickshell 0.3.0, src/io/fileview.cpp and src/io/jsonadapter.cpp.)
    //
    // So: one `writeAdapter()` per settle, never two in one turn, and never
    // one running inside the property write that triggered it. Thirty
    // assignments are thirty `adapterUpdated` signals, thirty restarts of this
    // timer, and one write.
    //
    // 150ms, THE SAME NUMBER pushTimer and tweakPushTimer already use, and the
    // second reason for it is the one they give: a slider dragged across a
    // hundred values was a hundred writes of the whole file, one per frame,
    // and now it is one. The shell still reacts on the frame -- every binding
    // is on the property, not on the file -- and the disk catches up once the
    // value stops moving.
    Timer {
        id: saveTimer

        interval: 150
        onTriggered: file.writeAdapter()
    }

    // WHAT THIS COSTS: up to 150ms of changes if the shell goes away inside
    // that window, which master did not risk because it wrote on the spot.
    // Nothing can be done about it from here, and that is measured rather than
    // assumed. `Component.onDestruction` on this singleton does not run -- not
    // on Qt.quit(), not on a SIGTERM, and not on the config reload that
    // happens every time a file in this tree is edited. Neither does a
    // Connections onto Qt.application's aboutToQuit. A flush that never fires
    // is worse than no flush, because the comment above it claims the case is
    // covered, so there is no flush.
    //
    // The exposure is one pointer gesture: the shell would have to die within
    // 150ms of the click that changed something. Everything before that click
    // is already on disk.

    FileView {
        id: file

        path: Quickshell.statePath("config.json")
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        // NOT `writeAdapter()`. See the note on saveTimer above: calling it
        // from this handler is what lost assignments, because the handler runs
        // INSIDE the property write and a second call in the same turn walks
        // back over the first. The signal only asks for a save; the timer is
        // what performs one.
        onAdapterUpdated: saveTimer.restart()
        // TWO THINGS ON LOAD, and the order matters. The migration reads the
        // raw text and rewrites the bar shape, so it has to finish before
        // anything is told the config is usable -- a consumer that armed itself
        // on `loaded` would otherwise see the pre-migration values for one turn.
        onLoaded: {
            try {
                root.migrateBarWidgets(JSON.parse(file.text()));
            } catch (e) {
                // A file this cannot parse is one FileView has already
                // complained about; there is nothing here worth a second
                // error, and the adapter has kept its defaults either way.
            }
        
            root.loaded = true;
        }
        // A machine with no file yet. THROUGH THE SAME TIMER as every other
        // save, so there is exactly one path from "the adapter changed" to
        // "the file is written" and no second one to keep correct. The file
        // appearing 150ms after first launch instead of immediately costs
        // nothing: `loaded` is already true, so nothing is waiting on it.
        onLoadFailed: {
            root.loaded = true;
            saveTimer.restart();
        }

        // The one thing that has to happen between the file being read and
        // anything being written back: a config in the old bar shape is folded
        // into the new one from the RAW TEXT, because the old keys are no
        // longer declared on the adapter and the first write would drop them.
        // See the migration section above. It parses the file a second time,
        // once per load, which is a few hundred bytes of JSON and is the price
        // of not keeping a dead shape declared forever.

        JsonAdapter {
            id: adapter

            property bool use24Hour: true
            property bool showDate: true
            property int notificationTimeoutLow: 10
            property int notificationTimeout: 10
            property int notificationTimeoutCritical: 30
            property bool nightLightScheduled: false
            property int nightLightFrom: 1200
            property int nightLightTo: 420
            // The directory under themes/ that draws the desktop. See the
            // theme section above for why this one has a real default rather
            // than an empty "decide for me".
            property string theme: "genesis"
            // See the monitor section above for what goes in these three and
            // why the empty values mean "decide for me" rather than "nothing".
            property string mainMonitor: ""
            property var barMonitors: []
            property string replayMonitor: ""
            // See the Recording section above. Every one of these was a
            // literal in modules/recorder until this page existed.
            property bool replayEnabled: true
            property int replaySeconds: 0
            property string replayStorage: "ram"
            property string replayDirectory: ""
            property string recordingDirectory: ""
            property string recordingContainer: "mp4"
            property int recordingFramerate: 60
            property string recordingCodec: ""
            property string recordingBitrateMode: "cbr"
            property int recordingBitrate: 40000
            property string recordingQuality: "very_high"
            property bool recordingDesktopAudio: true
            property bool recordingMicrophone: true
            property string recordingMicrophoneDevice: ""
            property string recordingAudioCodec: "aac"
            // One complete widget set per monitor; see the widget section
            // above. The eight `barLogo`-style booleans and the sparse
            // `barOverrides` map that used to sit here are gone, and a file
            // still carrying them is folded into this one on load -- which is
            // also why they cannot stay declared: an adapter writes back every
            // property it declares, so the old keys would never leave the file.
            property var barWidgetsByMonitor: ({})
        }
    }
}
