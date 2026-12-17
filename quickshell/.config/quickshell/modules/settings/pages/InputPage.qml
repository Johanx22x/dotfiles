// Mouse and keyboard: how far the pointer moves for a given push, and how
// fast a held key repeats.
//
// ALL OF IT IS THE COMPOSITOR'S. Whichever one is running owns libinput; the
// shell never sees a pointer event that is not already scaled by these
// numbers, and cannot apply any of them itself. Everything on this page goes
// out through `desktop-tweak` -- one state file, and one generated override
// file per flavor: tweaks.lua plus `hyprctl eval` on Hyprland, tweaks.kdl on
// niri, where writing the file IS applying it. See that script's header.
//
// SO THE PAGE ITSELF NEVER LEARNS WHICH COMPOSITOR IT IS ON. Every row means
// the same thing on both -- the pointer speed is libinput's -1.0..1.0 either
// way -- and the one asymmetry, which of them remembers the ACTIVE keyboard
// layout, is handled inside the script and inside Config.keyboardLayoutIndex.
// What the page asks is `Compositor.can("inputConfig")`, once, below.
//
// THE KEYBOARD LAYOUT IS HERE NOW, and this comment used to say the opposite:
// that the layout belongs to one machine and one person, and that a settings
// window writing it into a "shared generated file" would hand this machine's
// layout to the other one on the next pull. The second half of that was
// simply wrong. tweaks.lua is not shared -- it is generated, gitignored and
// machine-local, exactly like the monitors.lua sitting next to it -- so the
// argument that kept the layout out applied to a file that does not exist.
// What was true is that hyprland.lua must not carry it, and it still does not:
// what is tracked there is a plain `us` fallback, and the choice lives in the
// state file this page writes -- and the same is true of config.kdl on the
// other flavor. See desktop-tweak's header for the mechanism.
//
// The one thing that can still overrule it is local.lua or local.kdl, both
// read after the generated file. A machine that sets the layout there keeps
// whatever it says and should stop, if it wants this page to be in charge.
//
// WHAT IS NOT HERE, and each absence is a decision rather than a gap:
//
//   - Layout VARIANTS -- us(intl), es(dvorak), and about six hundred more.
//     They multiply a list of ninety-nine into one nobody can scroll, and the
//     variant is the part almost nobody needs: what people mean by "I need to
//     type in Spanish" is a layout. `desktop-tweak set layouts` takes what
//     this page offers, and a variant is still reachable by hand from the
//     machine's local config.
//   - kb_options, which is where xkb's own group switchers live
//     (grp:alt_shift_toggle and friends). Deliberately unused: they move an
//     index that dies with the session and that nothing outside the
//     compositor can read, so the bar would have no way of knowing what you
//     are typing in. SUPER + K goes through the script instead.
//   - Per-device settings, AND THIS ONE IS NOW AN ABSENCE ON BOTH SIDES OF
//     THE LINE. Hyprland can configure each mouse separately with hl.device,
//     and a page that offered it would need a device list, a per-device store
//     and a way to talk about a mouse that is not plugged in today. niri has
//     no per-device input configuration AT ALL, so on that flavor there is
//     nothing to offer even if the page wanted to -- which is why the one
//     real casualty, the DualSense's touchpad moving the pointer, is written
//     up in config.kdl's input block rather than here. The values on this page
//     are the defaults every device inherits, which is what somebody adjusting
//     their pointer speed actually means.
//   - Anything touchpad. There is no touchpad on this machine, and a section
//     that is always empty teaches the eye to skip the page.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs as Shell
import qs.components
import qs.modules.settings.model

Page {
    id: root

    // Pointer speed, keyboard repeat and the layout cycle are all pushed into
    // the compositor. No way to push them, no page.
    available: Compositor.can("inputConfig")

    title: "Input"
    glyph: Icons.mouse
    // "spanish", "latam" and "español" are in here on purpose: somebody
    // looking for this row is looking for the language they want to type in,
    // not for the word "layout". The list itself is searched separately, by
    // the field in that section.
    keywords: ["mouse", "pointer", "sensitivity", "speed", "acceleration",
        "accel", "scroll", "natural scroll", "keyboard", "repeat", "delay",
        "key repeat", "layout", "keymap", "xkb", "language", "spanish",
        "español", "latam", "latin american", "distribución", "accents",
        // "active layout" was a ROW here until the layout section was
        // redesigned -- the ChoiceRow that used to carry that label is gone,
        // and without this the words that reached this page for two months
        // reach nothing. The cycle rows are labelled with the layout's name
        // now, so "spanish" still finds it on its own.
        "dead keys", "ñ", "active layout", "cycle",
        // The input method section below. "japonés", "kana" and "kanji" are
        // here for the same reason "español" is above: somebody looking for
        // this row is looking for the language they want to type in, and the
        // words they will reach for are the language's own, not "input method".
        "input method", "ime", "japanese", "japonés", "fcitx", "fcitx5",
        "mozc", "kana", "hiragana", "katakana", "kanji", "romaji"]

    // The code-to-name table, asked for the first time this page is looked at.
    // See Config.ensureLayoutNames: nothing at startup needs ninety-nine
    // layout names, and the bar's pill shows the code.
    onOnScreenChanged: {
        if (!root.onScreen)
            return;

        Config.ensureLayoutNames();

        // Whether there is an input method engine installed at all. Asked here
        // rather than polled: the answer changes only when a package is
        // installed or removed, and both end with a trip back to this page.
        // Through `Shell` because QtQuick has an InputMethod of its own, and the
        // bare name is that one.
        Shell.InputMethod.probe();
    }

    // What the layout filter is holding.
    property string layoutQuery: ""

    // THE CYCLE IN THE ORDER SUPER + K WALKS IT, starting at the layout in
    // use, and this reverses what the page used to do -- so the old reasoning
    // goes first.
    //
    // The cycle used to be shown sorted by code. The store ROTATES on
    // Hyprland -- "us,latam" becomes "latam,us" when you switch -- so drawing
    // it as stored meant the segments of a ChoiceRow swapped places every
    // time one of them was clicked, and the next one you reached for had
    // moved out from under the pointer. Sorting is stable under rotation,
    // because a rotation changes the order and never the set, and that bought
    // a control that stayed still.
    //
    // What it cost was the ORDER, which is the only thing a cycle has beyond
    // its members. SUPER + K steps this list; a display that hides the
    // sequence cannot answer "and then what", and with three or four layouts
    // that is the entire question. The old comment said the order "was never
    // the right thing to read here" and pointed at the keybind. That was the
    // wrong way round: the keybind is where the order is FELT, which is
    // exactly why this is where it has to be READ.
    //
    // Anchoring the display at the active layout buys the order back and pays
    // less for it than sorting did:
    //
    //   - A ring has no first element, so it needs an anchor, and the layout
    //     you are typing in right now is the only one that means anything.
    //     Read down the list and you are reading what SUPER + K will do next.
    //   - It makes the two flavors draw the same thing. Hyprland rotates the
    //     stored list and niri keeps an index into it (see Config); rotating
    //     the display by that index hides a difference that was never the
    //     user's business.
    //   - The click that moves it is no longer ambiguous. What made the old
    //     control dangerous was that a click reshuffled the row you were
    //     about to press NEXT. Here the row you clicked moves to a place the
    //     list already names -- the top, because the top is what you are
    //     typing in -- and nothing else changes place.
    //
    // THE ORDER IS SHOWN AND NOT EDITED, which is a smaller claim than it
    // looks. With two layouts, the case this machine and most others are in,
    // a ring of two has one sequence and there is nothing to reorder. Past
    // that, "move this one up" means two different things underneath: on
    // Hyprland the stored list is the ring rotated to put the active layout
    // first, so a reorder has to be rewritten to preserve that, while on niri
    // the stored positions ARE the indices `niri msg action switch-layout`
    // takes, so rewriting them moves what the compositor is pointing at. One
    // control, two meanings, and on one flavor a silent change of the layout
    // you are typing in. Removing and adding again is two clicks, does the
    // same thing, and cannot mean anything else.
    readonly property var layoutCycle: {
        const list = Config.keyboardLayouts;
        if (list.length === 0)
            return [];

        const at = Config.keyboardLayoutIndex;
        const out = [];
        for (let i = 0; i < list.length; i++)
            out.push(list[(at + i) % list.length]);
        return out;
    }

    // Every layout xkb ships, for the section that ADDS one.
    //
    // ONE JOB, which is the whole change on this page: this list only ever
    // adds. It used to be the same rows that also switched and removed, with
    // the configured ones hoisted to the top wearing badges, so a click meant
    // "add" in one part of it and "switch to" in another and the answer to
    // "what am I using" was mixed into the answer to "what could I use". The
    // cycle has its own section above now, and nothing in this one moves it.
    //
    // The configured ones are still IN the list, dimmed and saying so, rather
    // than dropped: a search for "spanish" that came back empty because the
    // layout was already configured would read as the search being broken.
    //
    // Plain alphabetical, with nothing hoisted -- there is nothing up here
    // worth reaching first any more. While there is a query the order is the
    // score's, because then the list is an answer to what was typed rather
    // than a list to look down.
    readonly property var layoutRows: {
        const names = Config.layoutNames;
        const all = Object.keys(names).map(code => ({ code, name: names[code] }));

        // Before the process has come back there is nothing to list except
        // what is already configured, which at least draws the section
        // instead of an empty card.
        const rows = all.length > 0 ? all
            : Config.keyboardLayouts.map(code => ({ code, name: code }));

        const query = root.layoutQuery.trim();

        if (query !== "") {
            return rows
                .map(row => ({
                    row,
                    // The name and the code both, scored separately and the
                    // better one kept: "spanish" has to find latam and "lat"
                    // has to find it too, and neither string contains the
                    // other's answer.
                    score: Math.max(Fuzzy.score(row.name, query), Fuzzy.score(row.code, query))
                }))
                .filter(scored => scored.score >= 0)
                .sort((a, b) => b.score - a.score)
                .map(scored => scored.row);
        }

        return rows.slice().sort((a, b) => a.name.localeCompare(b.name));
    }

    // Add one to the end of the cycle. The end and not the front: adding a
    // layout is not the same as asking to type in it, and a list that jumped
    // you into Greek because you were curious what it was called would be
    // worse than one extra click.
    function addLayout(code: string): void {
        if (Config.keyboardLayouts.includes(code))
            return;
        if (Config.keyboardLayouts.length >= Config.keyboardLayoutMax)
            return;

        Config.setKeyboardLayouts(Config.keyboardLayouts.concat([code]));
    }

    // Take one out. Removing the active one is allowed and does the obvious
    // thing -- whatever is next becomes active, because the first entry IS the
    // active one. The last one cannot go: a keyboard has to be something.
    function removeLayout(code: string): void {
        if (Config.keyboardLayouts.length <= 1)
            return;

        Config.setKeyboardLayouts(Config.keyboardLayouts.filter(other => other !== code));
    }

    Section {
        glyph: Icons.mouse
        title: "Mouse"

        // STORED IN HUNDREDTHS AND SHOWN AS A FRACTION. Hyprland takes
        // -1.0..1.0 and the script keeps whole numbers, because bash has no
        // floating point and a shell script that shells out to bc to check a
        // number is a shell script looking for a different language. The
        // conversion happens once, here and in the script, and the two agree
        // because neither of them rounds.
        StepperRow {
            glyph: Icons.mouse
            label: "Pointer speed"
            value: Config.sensitivity
            from: -100
            to: 100
            step: 5
            display: (Config.sensitivity / 100).toFixed(2)
            onMoved: value => Config.setTweak("sensitivity", value)

            hint: "Zero is the hardware's own speed, which is what libinput "
                + "reports before anything is applied to it. Negative is "
                + "slower, positive is faster; this is not a DPI setting and "
                + "the mouse's own is untouched."
        }

        ChoiceRow {
            glyph: Icons.tune
            label: "Acceleration"
            options: [
                { label: "Adaptive", value: "adaptive" },
                { label: "Flat", value: "flat" }
            ]
            value: Config.accel
            onChosen: value => Config.setTweak("accel", value)

            hint: "Adaptive moves the pointer further when the mouse moves "
                + "faster, which is what a desktop expects. Flat maps "
                + "movement one to one at any speed, which is what a game "
                + "expects — if you have ever turned acceleration off in a "
                + "shooter, this is that setting."
        }

        ToggleRow {
            glyph: Icons.swapVertical
            label: "Natural scrolling"
            checked: Config.naturalScroll
            onToggled: value => Config.setTweak("natural-scroll", value ? 1 : 0)
        }
    }

    Section {
        glyph: Icons.keyboard
        title: "Keyboard"

        // THE TWO HALVES OF HOLDING A KEY DOWN, and they are easy to confuse
        // because both are "how fast does it repeat". The delay is how long
        // before the first repeat -- the guard against a key held a moment too
        // long turning into ten characters. The rate is how quickly they come
        // after that.
        StepperRow {
            glyph: Icons.keyboard
            label: "Repeat delay"
            value: Config.repeatDelay
            from: 150
            to: 800
            step: 25
            suffix: " ms"
            onMoved: value => Config.setTweak("repeat-delay", value)

            hint: "How long a key has to be held before it starts repeating."
        }

        StepperRow {
            glyph: Icons.keyboard
            label: "Repeat rate"
            value: Config.repeatRate
            from: 10
            to: 80
            step: 5
            suffix: "/s"
            onMoved: value => Config.setTweak("repeat-rate", value)

            hint: "Characters per second once it has started."
        }
    }

    // ---------------- Layout ----------------
    //
    // A CYCLE AND NOT A SINGLE CHOICE, because the thing people do with this
    // is switch back and forth: code in English, write in Spanish, and back.
    // One layout at a time would mean coming to this window twice a paragraph.
    // SUPER + K and the pill on the bar both step it.
    //
    // TWO SECTIONS, EACH WITH ONE VERB. "Layout cycle" is what you have: the
    // order is the order SUPER + K walks, the first is the one in use, a click
    // switches to it and the x takes it out. "Add a layout" is the hundred or so
    // you could have, and a click there adds one and never does anything else.
    Section {
        glyph: Icons.keyboard
        title: "Layout cycle"

        Repeat {
            model: root.layoutCycle

            ListRow {
                id: cycled

                required property string modelData

                // The list starts at the layout in use -- see layoutCycle -- and
                // the one after it is where SUPER + K goes.
                readonly property bool active: cycled.modelData === root.layoutCycle[0]
                readonly property bool next: cycled.modelData === root.layoutCycle[1]

                label: Config.layoutName(cycled.modelData)

                // In capitals because that is what the bar shows.
                badge: cycled.modelData.toUpperCase()
                badgeTone: cycled.active ? "good" : "muted"
                selected: cycled.active

                // The one that SUPER + K takes you to, wearing the key that takes
                // you there. It is what makes the order legible without a caption.
                keys: cycled.next ? ["SUPER", "K"] : []

                // The last remaining layout cannot go: a keyboard has to be
                // something.
                buttons: Config.keyboardLayouts.length > 1
                    ? [{ id: "remove", glyph: Icons.close, danger: true }] : []

                // The row that already says yes is not a target.
                interactive: !cycled.active

                onChosen: Config.useKeyboardLayout(cycled.modelData)
                onPressed: root.removeLayout(cycled.modelData)
            }
        }

        // What the list cannot say: that the sequence wraps, and that the same
        // thing is a click away on the bar.
        Note {
            text: Config.keyboardLayouts.length > 1
                ? "SUPER + K steps to the next one and wraps at the end. So "
                  + "does clicking the layout on the bar."
                : "One layout, so there is nothing to step. Add a second "
                  + "below and SUPER + K starts cycling."
        }
    }

    Section {
        glyph: Icons.search
        title: "Add a layout"

        // The ceiling is xkb's and not this window's: a keymap holds four
        // groups, and a fifth layout is accepted by the parser and then never
        // reached by the cycle. Said out loud only when it is reached -- a
        // limit nobody is near is a sentence that teaches the eye to skip
        // this part of the page. First, because it is the reason nothing in
        // the list can be clicked.
        Note {
            visible: Config.keyboardLayouts.length >= Config.keyboardLayoutMax

            text: "Four layouts is the most an xkb keymap can hold. Remove "
                + "one above before adding another — a fifth would be "
                + "accepted and then never reached."
            tone: "warning"
        }

        // It does not grab the keyboard: the page is mostly steppers and
        // switches, and whoever came for the pointer speed would lose the first
        // thing they typed.
        FieldRow {
            live: true
            placeholder: "Search layouts"
            onEdited: text => root.layoutQuery = text
        }

        Group {
            long: true

            Repeat {
                model: root.layoutRows
                key: "code"

                ListRow {
                    id: entry

                    required property var modelData

                    readonly property bool configured:
                        Config.keyboardLayouts.includes(entry.modelData.code)
                    readonly property bool addable: !entry.configured
                        && Config.keyboardLayouts.length < Config.keyboardLayoutMax

                    // A hundred of them would drown every other answer. The ones
                    // in the cycle above can be searched for instead.

                    // Asked for and not read off the entry, which is the old one in
                    // a row that has moved: see Repeat. The names arrive late and
                    // reorder the list.
                    label: Config.layoutName(entry.modelData.code)

                    // The code, always: it is what the bar shows and what every
                    // command takes, so this is where somebody learns that the
                    // pill saying LATAM is this row.
                    reading: entry.modelData.code

                    // What a click would do, or that there is nothing to do. One
                    // already in the cycle is neither hidden nor clickable -- it
                    // is answered.
                    mark: entry.configured ? "In cycle" : "+"
                    interactive: !entry.configured

                    // Dimmed rather than hidden while the cycle is full: a list
                    // that dropped a hundred rows when you added a fourth layout
                    // would look broken.
                    enabled: entry.addable || entry.configured

                    onChosen: root.addLayout(entry.modelData.code)
                }
            }
        }
    }

    // ---------------- Japanese input ----------------
    //
    // ON THIS PAGE RATHER THAN A PAGE OF ITS OWN, and the trade is worth
    // naming because it is not free. This page is gated
    // `available: Compositor.can("inputConfig")`, so under a compositor the
    // shell does not recognise the row goes with the page -- and whether kana
    // can be typed has nothing to do with whether pointer speed can be pushed.
    // The alternative was a sixteenth page, which renumbers every
    // `qs ipc call settings page N` after it and moves the rail counts
    // tests/wheel-and-click.py pins. Both shipped compositors answer true,
    // `input-method` works from a terminal on any of them, and "Input" is
    // where somebody looks for how they type.
    Section {
        glyph: Icons.keyboard
        title: "Japanese input"

        // FIRST, AND ABOVE THE SWITCH. A row that silently does nothing is the
        // thing this says out loud instead.
        Note {
            visible: !Shell.InputMethod.available

            text: "Nothing below will produce a kana: there is no input method "
                + "engine installed. Tick input-method in "
                + "`./install.sh apply optional`, and `input-method show` says "
                + "what it looked for."
            tone: "warning"
        }

        // Disabled rather than hidden, for the reason NightLightSection gives:
        // the switch is still the clearest statement of what the machine is
        // doing, and a row that explains itself beats a row that vanishes.
        ToggleRow {
            glyph: Icons.keyboard
            label: "Japanese input method"
            checked: Shell.InputMethod.enabled
            enabled: Shell.InputMethod.available

            onToggled: value => Shell.InputMethod.setEnabled(value)
        }

        Note {
            visible: Shell.InputMethod.enabled && Shell.InputMethod.available

            text: "Ctrl+Space switches between the ordinary keyboard and "
                + "Japanese. Wayland applications follow at once; Qt and "
                + "XWayland ones read XMODIFIERS at login and follow from the "
                + "next one. Turning this off stops the engine now and keeps "
                + "it from starting again."
        }
    }
}
