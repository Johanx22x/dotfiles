// How the desktop looks: how solid its surfaces are, what it is set in, how
// its windows are spaced and what the pointer looks like.
//
// NEARLY EVERY SETTING ON THIS PAGE REACHES PAST THE SHELL, which is why they
// are here together rather than filed under the bar or the window. Each is a
// file under ~/.local/state that a script writes and several programs read;
// the shell is only the first of those readers. See Config.qml for the shape
// and bin/desktop-opacity for the sibling that started it.
//
// THE THEME AT THE TOP IS THE EXCEPTION, and it is here because a person
// looking for how the desktop looks looks here, not because it shares the
// plumbing. Nothing outside the shell owns it, so it is on the JsonAdapter in
// Config.qml rather than in a state file -- the section beside `theme` there
// argues that against the rule WallpaperPage.qml's header states.
//
// Nothing here is a Theme constant, and the line between the two is the one
// Config.qml's header draws: Theme.qml is a design system whose values are
// decisions with reasons written beside them, and this page holds the ones
// where there is no right answer -- or, in the case of the gaps and the
// rounding, the ones the shell does not draw at all.

pragma ComponentBehavior: Bound

import Quickshell.Io
import QtQuick
import qs
// Themes, which is what knows the themes on disk and which one is drawn. A
// singleton is not in scope just because it is one -- its directory has to be
// imported, and this one lives a level above the settings modules.
import qs.modules
import qs.modules.settings.model

Page {
    id: root

    title: "Appearance"
    glyph: Icons.palette
    // "genesis" for the same reason the three scheme names are here: the words
    // somebody searches with are the names of the things, not the headings
    // this page prints over them.
    keywords: ["opacity", "transparency", "glass", "font", "type", "size",
        "gaps", "spacing", "rounding", "corners", "border", "cursor",
        "pointer", "mouse pointer", "colour", "color", "scheme", "palette",
        "theme", "genesis", "tokyo night", "catppuccin", "gruvbox"]

    // The installed cursor themes, asked for once when the page is
    // looked at. `desktop-tweak themes` lists the icon themes that have a
    // cursors/ directory -- an icon theme without one is an application
    // icon set, and offering it would produce a choice that does nothing.
    property var cursorThemes: []

    // The schemes the repository ships, in the same way and for the same
    // reason: they are files in `schemes/`, so the list is whatever is on disk
    // and a copy of it written here would be wrong the day one is added.
    // `{ name, label }` per entry -- the name is what the script takes, the
    // label is what a person reads.
    property var schemes: []

    // The pinned scheme's human label, out of the same list the picker reads.
    // Falls back to the identifier: `desktop-scheme list` is a process, so
    // there is a moment before it answers, and a theme that pins a scheme this
    // machine does not have never gets a row at all.
    readonly property string pinnedLabel: {
        for (const s of root.schemes)
            if (s.name === Theme.pinnedScheme)
                return s.label;
        return Theme.pinnedScheme;
    }

    onOnScreenChanged: {
        if (root.onScreen && !themeQuery.running)
            themeQuery.running = true;
        if (root.onScreen && !schemeQuery.running)
            schemeQuery.running = true;
    }

    Process {
        id: themeQuery

        command: ["desktop-tweak", "themes"]

        stdout: StdioCollector {
            onStreamFinished: root.cursorThemes =
                (text || "").split("\n").filter(line => line.trim() !== "")
        }
    }

    Process {
        id: schemeQuery

        command: ["desktop-scheme", "list"]

        stdout: StdioCollector {
            // NAME<TAB>Label. Split on the FIRST tab only, the same rule
            // Config.qml's readers of these stores follow -- a label is free
            // text and nothing stops one carrying another.
            onStreamFinished: root.schemes = (text || "").split("\n")
                .filter(line => line.trim() !== "")
                .map(line => {
                    const at = line.indexOf("\t");
                    return at < 0
                        ? ({ name: line.trim(), label: line.trim() })
                        : ({ name: line.slice(0, at), label: line.slice(at + 1).trim() });
                })
        }
    }

    // ---------------- Theme ----------------
    //
    // FIRST ON THE PAGE, and it took the place the colour scheme below used to
    // hold. The argument written there is still the right one and it just
    // points somewhere else now: the scheme decides what the desktop is MADE
    // of, and the theme decides what draws it at all -- the bar, the launcher,
    // the notifications, this window. It is the only setting in the shell that
    // changes which QML is loaded rather than what some of it evaluates to.
    //
    // A LIST, FOR THE SAME REASON THE SCHEMES BELOW ARE ONE and with less room
    // for argument. ChoiceRow's ceiling is about four options, a picker was
    // deleted from this very page for walking past it, and the set here is a
    // DIRECTORY LISTING -- `cp -r genesis tokyo` is a second theme, which the
    // header of modules/Themes.qml says out loud as a design goal. There are
    // one or two today and the number is not the shell's to know. That there
    // are two lists of this shape stacked on one page is the trade, and it is
    // the same trade the scheme picker already took.
    //
    // NO "Applying…" HERE, unlike the schemes. A scheme ends in a matugen
    // render over fourteen files and a second of waiting; a theme is a
    // property write that re-sources some loaders, and it is done before the
    // click is finished. A busy state would be a control going quiet for a
    // wait that does not happen.
    Section {
        // NOT Icons.palette, which is two rows down and is the colour's. There
        // is no theme glyph in Icons.qml and adding one is another change's to
        // make; md-widgets is the honest one of the ones there, since a theme
        // IS the set of surfaces that draws the desktop. BarPage uses it for
        // the widgets on the bar, which are a handful of what a theme draws.
        glyph: Icons.widgets
        title: "Theme"

        Repeat {
            model: Themes.available
            key: "name"

            ListRow {
                id: theme
                searchable: true

                required property var modelData

                glyph: Icons.widgets
                // The manifest's title and not the directory name, the same
                // call the scheme rows make about their identifiers: `genesis`
                // is what `Config.theme` holds and what
                // themes/genesis/README.md documents, and a settings window is
                // not where it belongs.
                label: theme.modelData.title

                // WHAT IS DRAWN AND NOT WHAT IS CONFIGURED: a reading, never a
                // prediction. The two differ in exactly one case and it is the
                // case worth being right about -- a configured theme whose
                // manifest stopped being readable falls back, and the picker
                // then marks the theme that is actually on screen.
                selected: Themes.name === theme.modelData.name

                // A THEME THIS SHELL CANNOT DRAW IS SHOWN AND NOT HIDDEN.
                // Themes.qml falls back for one, so offering it would be a row
                // that silently does nothing -- but dropping it from the list
                // is the same silence one step earlier, and the person it
                // happens to is somebody who just put a theme in themes/ and
                // is looking here to find out why nothing changed. The row is
                // where that answer goes.
                enabled: theme.modelData.fault === ""

                // "in use" comes first: for a theme that is being drawn and has
                // since stopped being drawable, what is on screen is the more
                // useful of the two things to say.
                mark: theme.selected ? "in use"
                    : theme.modelData.fault === "interface" ? "unsupported"
                    : theme.modelData.fault === "unreadable" ? "unreadable" : ""
                hoverMark: theme.enabled ? "use" : ""

                // ONE PROPERTY, ONE WRITE. Config.qml's saveTimer section is
                // the reason that is worth saying: two writes in one
                // synchronous turn and the first is reverted, in memory and on
                // disk. There is nothing else to write -- Themes reads this
                // and everything that draws reads Themes.
                onChosen: Config.theme = theme.modelData.name
            }
        }

        // ONLY WHEN THERE IS SOMETHING GREYED OUT TO EXPLAIN. A permanent line
        // about what a theme is and where one comes from would be a settings
        // window teaching the filesystem.
        // A greyed-out row is different: it is a question the window itself
        // raised, and this is the only place the answer can go.
        Note {
            visible: Themes.available.some(entry => entry.fault !== "")
            text: "A theme that is greyed out is on disk but cannot be drawn "
                + "by this shell: its manifest asks for an interface this "
                + "version does not speak, or cannot be read at all."
        }
    }

    // ---------------- Colour ----------------
    //
    // THE SECOND-LARGEST THING ON THE PAGE, and it was the first until the
    // theme above it arrived: everything BELOW moves a number, and this
    // decides what the desktop is made of.
    //
    // ONE CONTROL, AND IT USED TO BE TWO. Beside this list there was an
    // "Accent from" row -- wallpaper, scheme, or a colour typed into a field
    // underneath -- and it is gone rather than hidden. The accent is the
    // wallpaper's contribution to the desktop, a blue picture giving a blue
    // desktop; the scheme is what the desktop is MADE of. Neither of the other
    // two sources was answering a question anybody had. What came out with it
    // is in bin/desktop-scheme, above `accent_args`.
    // What the theme itself lets you choose. The rows come out of its manifest,
    // so a theme with no options has no rows and the core knows none by name.
    Repeat {
        model: Themes.optionGroups
        key: "title"

        Section {
            id: group
            required property var modelData
            title: group.modelData.title

            Repeat {
                model: group.modelData.options.filter(option => option.choices)
                key: "key"

                ChoiceRow {
                    id: choice
                    required property var modelData
                    searchable: true
                    glyph: Icons.tune
                    label: choice.modelData.label
                    hint: choice.modelData.hint ?? ""
                    options: choice.modelData.choices
                    value: Themes.option(choice.modelData.key)
                    onChosen: value => Themes.setOption(choice.modelData.key, value)
                }
            }

            Repeat {
                model: group.modelData.options.filter(option => typeof option.default === "number")
                key: "key"

                StepperRow {
                    id: number
                    required property var modelData
                    searchable: true
                    glyph: Icons.tune
                    label: number.modelData.label
                    hint: number.modelData.hint ?? ""
                    value: Themes.option(number.modelData.key) ?? 0
                    from: number.modelData.from
                    to: number.modelData.to
                    step: number.modelData.step
                    suffix: number.modelData.suffix ?? ""
                    onMoved: value => Themes.setOption(number.modelData.key, value)
                }
            }

            Repeat {
                model: group.modelData.options.filter(option => typeof option.default === "boolean")
                key: "key"

                ToggleRow {
                    id: toggle
                    required property var modelData
                    searchable: true
                    glyph: Icons.tune
                    label: toggle.modelData.label
                    description: toggle.modelData.hint ?? ""
                    checked: Themes.option(toggle.modelData.key) === true
                    onToggled: value => Themes.setOption(toggle.modelData.key, value)
                }
            }
        }
    }

    Section {
        glyph: Icons.palette
        title: "Colour"

        // A LIST AND NOT A ChoiceRow, which every other choice on this page is.
        //
        // ChoiceRow puts its own ceiling at about four options (see the note at
        // the top of it), and the cursor theme picker was deleted from this
        // very page for walking past it -- at a pack's worth of themes the
        // segments were dots. The set here is OPEN in exactly the same way: a
        // scheme is a JSON file dropped into `schemes/`, the list is read from
        // `desktop-scheme list` rather than written down, and the release this
        // sits on already took it from one to three. A control that cannot grow
        // past four is the wrong shape for a set whose size is a directory
        // listing.
        //
        // The trade accepted is vertical space and one page holding two shapes
        // of picker. The font row below stays segments because ITS set is
        // closed and always three: the Nerd Font variants, and nothing else can
        // ever be offered there without filling the shell with tofu.
        // A THEME THAT PINS A SCHEME HAS ALREADY ANSWERED THIS QUESTION.
        //
        // `pinned` in a theme's manifest means the whole desktop wears that
        // scheme for as long as the theme is drawn: entering it runs
        // `desktop-scheme pin` and leaving it runs `unpin`, so kitty, GTK, Zen
        // and this shell move together. A picker that stayed live underneath
        // that is offering a choice the theme takes back, and the first person
        // to meet one said so: a theme whose look is fixed must not keep asking
        // which colours you want.
        //
        // SAID RATHER THAN HIDDEN. An empty section would read as a bug, and
        // the fact worth knowing -- that the theme is deciding, and which
        // scheme it decided on -- is exactly what the picker can no longer
        // show. So the rows go and a reading takes their place.
        //
        // Theme.pinnedScheme and NOT the manifest: Theme.qml resolves the
        // manifest, falls back when a theme names a scheme this machine does
        // not have, and follows Themes.name -- what is DRAWN -- rather than
        // Config.theme. Reading the manifest here would be a second answer to
        // a question that already has one.
        InfoRow {
            visible: Theme.pinnedScheme !== ""
            glyph: Icons.palette
            label: root.pinnedLabel
            description: `The ${Themes.title} theme sets the colours for the whole desktop, so there is nothing to choose here. Switch themes above to change them.`
        }

        Repeat {
            model: Theme.pinnedScheme === "" ? root.schemes : []
            key: "name"

            ListRow {
                id: scheme
                searchable: true

                required property var modelData

                glyph: Icons.palette
                label: scheme.modelData.label
                selected: Config.scheme === scheme.modelData.name

                // THE ROW THAT WAS CLICKED IS THE ROW THAT SAYS SO. A spinner
                // at the top of the section would be true and useless: it
                // cannot answer the only question there is while the desktop is
                // mid-change, which is whether it took the one that was pressed.
                //
                // Not the opposite of `selected`: `desktop-scheme` writes its
                // state file before it starts the render, so a row becomes the
                // one in use a moment before it stops being applied. While both
                // are true the word is the one about to stop being true.
                busy: Config.schemeApplying === scheme.modelData.name
                mark: scheme.busy ? "Applying…" : scheme.selected ? "in use" : ""
                hoverMark: "use"

                // AND EVERY ROW GOES QUIET, not only that one. Applying ends in
                // `wallpaper-switch reapply` -- a full matugen render over
                // fourteen files and several applications signalled afterwards
                // -- so there is a second or more in which three clicks in a row
                // are three renders writing the same files, with the last to
                // FINISH winning rather than the last to be asked for.
                // Config.setScheme refuses the second one as well; this is what
                // makes the refusal visible instead of silent.
                enabled: Config.schemeApplying === ""

                onChosen: Config.setScheme(scheme.modelData.name)
            }
        }
    }

    Section {
        title: "Transparency"

        StepperRow {
            glyph: Icons.display
            label: "Desktop opacity"
            // Stored as a fraction, shown as percent: see the note on opacity
            // in Config.qml.
            value: Math.round(Config.opacity * 100)
            // The floor is legibility and not taste: below 40% small text
            // over a bright wallpaper stops being readable however much blur
            // sits behind it. The script enforces the same pair.
            from: 40
            to: 100
            // Fives, not ones. Below about 5% the change is not visible on a
            // surface this size, so single steps would mostly be clicks that
            // do nothing on screen.
            step: 5
            suffix: "%"
            onMoved: value => Config.setOpacity(value / 100)

            // Deliberately NOT a list of app names. The first version of this
            // named the three it knew about, which is a note that goes stale
            // the moment the script learns a fourth -- and a settings window
            // is the last place that should be telling you something that is
            // no longer true.
            hint: "Applies to most surfaces immediately. "
                + "Some apps only read it at startup and will not "
                + "follow until they are restarted."
        }

        // AND THE SHELL ITSELF MAY BE OUT OF ITS REACH, which is the one thing
        // the hint above cannot say for itself.
        //
        // This dial belongs to the person at the keyboard and it moves four
        // programs: kitty, Zen, Nautilus and this shell. The first three are
        // windows and it will always move them. The fourth is the desktop's
        // own chrome, and a theme whose look IS a transparency -- Windows,
        // whose taskbar and flyouts are acrylic -- sets its own and stops
        // following. That is the same bargain `pinned` makes with the colour
        // scheme one section up: a theme that fixes its look has taken the
        // control away for as long as it is drawn.
        //
        // Said rather than hidden, and said HERE rather than in the hint,
        // because the row is still live and still doing three quarters of its
        // job. Hiding the slider would take the terminal with it.
        InfoRow {
            visible: Theme.themeSurfaceAlpha > 0
            glyph: Icons.palette
            label: `The ${Themes.title} theme draws its own surfaces at ${Theme.themeSurfaceAlpha}%`
            description: "The slider above still moves the terminal and other "
                + "windows. Switch themes to give it the shell back."
        }
    }

    Section {
        title: "Windows"

        // THE COMPOSITOR'S, NOT THE SHELL'S, which is why it sits in its own
        // section rather than under Transparency: it is drawn around every
        // window on the machine, and this window is only the place that asks
        // for it. It applies the moment the number changes, to windows already
        // open as well as new ones -- unlike the opacity above, which new
        // windows pick up and old ones do not.
        //
        // WHAT IT MOVES IS NOT THE SAME EDGE ON BOTH FLAVORS, and the name on
        // the row is the honest one for either. Hyprland has one border, drawn
        // outside the window's own area. niri has two -- a border that takes
        // space INSIDE the layout and a focus ring drawn outside -- so this
        // moves the ring, which is the one that behaves like Hyprland's.
        // Zero turns it off rather than drawing an edge nobody can see.
        StepperRow {
            glyph: Icons.windowTiles
            label: "Window border"
            value: Config.borderSize
            from: 0
            to: 6
            step: 1
            suffix: " px"
            onMoved: value => Config.setTweak("border", value)

            hint: "Zero removes it entirely. The colour comes from the "
                + "wallpaper and is not set here."
        }

        // TWO GAPS AND NOT ONE, because they are genuinely different
        // measurements and setting them together is the thing that looks
        // wrong: the space between two windows is counted twice -- each of
        // them contributes gaps_in -- while the space to the edge of the
        // screen is counted once. Equal numbers give a border round the
        // desktop that is half the width of the seams inside it.
        StepperRow {
            glyph: Icons.gaps
            label: "Gap between windows"
            value: Config.gapsIn
            from: 0
            to: 40
            step: 1
            suffix: " px"
            onMoved: value => Config.setTweak("gaps-in", value)

            hint: "Counted on both sides of a seam, so two tiled windows sit "
                + "twice this far apart. On a compositor with a single gap "
                + "value this is that gap."
        }

        StepperRow {
            glyph: Icons.gaps
            label: "Gap to the screen edge"
            value: Config.gapsOut
            from: 0
            to: 80
            step: 2
            suffix: " px"
            onMoved: value => Config.setTweak("gaps-out", value)

            hint: "The margin the tiled area leaves around itself. This is "
                + "also what the bar sits in, so taking it to zero puts "
                + "windows under the bar rather than beside it. Below the gap "
                + "between windows it stops shrinking: that gap is already "
                + "there."
        }

        StepperRow {
            glyph: Icons.rounding
            label: "Corner rounding"
            value: Config.rounding
            from: 0
            to: 30
            step: 1
            suffix: " px"
            onMoved: value => Config.setTweak("rounding", value)

            hint: "The compositor's own corners, on every window. The shell's "
                + "surfaces have their own radius and do not follow this — "
                + "see the note above `rounding` in hyprland.lua about why "
                + "the two are set apart from each other."
        }
    }

    // ---------------- Pointer ----------------
    //
    // ITS OWN SECTION AND NOT PART OF "Windows", because it is the one thing
    // on this page that is not drawn by the compositor at all. The size has
    // to be told to three different parties -- the compositor for the session,
    // the environment for anything started afterwards, and GTK through its own
    // settings -- which is what the `desktop-tweak` script exists to keep in
    // step. See its header: how many of the three need telling separately is
    // itself a difference between the two flavors.
    Section {
        glyph: Icons.cursor
        title: "Pointer"

        StepperRow {
            glyph: Icons.cursor
            label: "Cursor size"
            value: Config.cursorSize
            from: 16
            to: 48
            step: 4
            suffix: " px"
            onMoved: value => Config.setTweak("cursor-size", value)

            hint: "Applies to windows opened from now on. Ones already up "
                + "keep the size they started with — the pointer is chosen "
                + "by each client, not painted over the screen."
        }

        // FOLLOWS THE WALLPAPER UNLESS TOLD NOT TO. `cursor-match` runs at
        // the end of every wallpaper change and hands `cursor-theme` whichever
        // installed theme sits closest to the new accent, so the pointer comes
        // from the same palette as everything else on screen. It measures in
        // CIELAB rather than by hue, which is why a wallpaper that lands
        // between two blues does not pick the wrong one.
        //
        // NO PICKER BESIDE IT ANY MORE. There was one, and it was a ChoiceRow
        // -- segments, sized for the three or four options every other choice
        // on this page has. This machine installs a pack of them, and at that
        // count the segments are dots: a control you cannot read and cannot
        // aim at. The pointer is chosen by the wallpaper, so the row was
        // answering a question nobody was asking often enough to pay for it.
        // `desktop-tweak set cursor-theme` still picks one by hand, and still
        // turns the matching off by doing so.
        //
        // Gated on the theme count all the same: with nothing to choose
        // between, matching has no answer to give and the switch would be a
        // control over an empty set.
        ToggleRow {
            visible: root.cursorThemes.length > 1

            glyph: Icons.image
            label: "Match the wallpaper"
            checked: Config.cursorAuto
            onToggled: value => Config.setTweak("cursor-auto", value ? 1 : 0)
        }
    }

    Section {
        title: "Type"

        StepperRow {
            glyph: Icons.textSize
            label: "Interface size"
            value: Config.fontSize
            from: 8
            to: 16
            step: 1
            suffix: " pt"
            onMoved: value => Config.setFont(value, Config.fontFamily)

            hint: "Points, the same unit the terminal measures in — the two "
                + "move together. Icons and the logo scale with it."
        }

        // THE LIST IS SHORT ON PURPOSE AND IT IS NOT A TASTE DECISION. Every
        // icon in this shell is a Nerd Font codepoint drawn as text in
        // Theme.fontFamily. Offer a family without the glyph set and the bar,
        // the island and this window fill with tofu boxes -- including the
        // glyph on the button that would let you change it back.
        //
        // What is left is still a real choice: the terminal-shaped default,
        // the strictly monospaced variant, and the proportional one, which is
        // the interesting one for a window that is mostly prose.
        ChoiceRow {
            glyph: Icons.tune
            label: "Interface font"
            options: [
                { label: "Default", value: "JetBrainsMono Nerd Font" },
                { label: "Mono", value: "JetBrainsMono Nerd Font Mono" },
                { label: "Propo", value: "JetBrainsMono Nerd Font Propo" }
            ]
            value: Config.fontFamily
            onChosen: value => Config.setFont(Config.fontSize, value)

            hint: "Only Nerd Font variants are offered: every icon in this "
                + "shell is a glyph from this font, and a family without them "
                + "would leave empty boxes everywhere."
        }
    }
}
