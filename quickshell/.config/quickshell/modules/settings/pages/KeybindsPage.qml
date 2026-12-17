// The keybinds page: every chord the compositor is holding right now, what
// the ones that say so are for, and the ones that answer the same keystroke.
//
// IT READS AND IT DOES NOT WRITE, and that is a decision about what can be
// known, not a corner cut. hyprland.lua is Lua, so every bind reaches
// `hyprctl binds -j` as `"dispatcher": "__lua"` with `"arg"` set to an
// integer -- an index into a callback registry that lives inside the
// compositor's Lua state and means nothing outside it. The chord is knowable
// and the prose description is knowable; WHAT THE BIND DOES is not. An editor
// has to read a bind back before it can offer to change it, and this one
// cannot be read back: "SUPER W runs callback 12" is not something anyone can
// edit, and rewriting it from a form would mean writing a bind whose old body
// nothing here ever saw.
//
// The two ways out were both tried and both are closed. `hyprctl keyword
// bind ...` is refused on this machine -- "keyword can't work with non-legacy
// parsers" -- and `hyprctl eval 'hl.bind(...)'` does take, but only until the
// next `hyprctl reload` re-runs hyprland.lua and erases it. A setting that
// survives until the next reload is worse than no setting at all.
//
// And the file it would have to write is not a list to be regenerated: 981
// lines, roughly ninety of them prose explaining why each key sits where it
// does, plus a `for` loop that turns two `hl.bind` calls into the twenty
// workspace binds this page lists. It is git-tracked and stowed, and a
// generator pointed at it would produce a correct list of binds while
// destroying the only record of why they are those binds. So hyprland.lua
// stays the source and this page stays a view of it.
//
// WHAT THIS SHOWS THAT THE CHEATSHEET DOES NOT. The cheatsheet answers "what
// can I do", so it drops binds with no description on purpose. This page also
// answers "is that key already taken", which is the opposite filter: an
// undescribed bind is exactly the one you are about to collide with, so it is
// listed too, marked as undescribed rather than left blank.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules
import qs.modules.cheatsheet
import qs.modules.settings.model

Page {
    id: root

    // This page LISTS what is bound, which means reading it back out of the
    // compositor. Nothing to read, nothing to list.
    available: Compositor.can("bindsIntrospection")

    title: "Keybinds"
    glyph: Icons.keyboard
    // "conflict" and "taken" are the questions this page answers that its own
    // title does not say out loud.
    keywords: [
        "keybind", "keybinding", "hotkey", "shortcut", "shortcuts", "keys",
        "keyboard", "bind", "chord", "conflict", "hyprland", "niri"
    ]

    // WHAT A ROW WITH NOTHING TO SAY FOR ITSELF SAYS, and the point of it is
    // the second half: where to go and write a description. It read "no
    // description in hyprland.lua" unconditionally, which on this machine is
    // twenty-eight rows telling a niri session to edit a Hyprland config that
    // is not there. The file comes from the compositor facade now -- see
    // bindsFile in compositor/CompositorBackend.qml -- and the sentence drops
    // the words rather than guessing when there is nothing to ask.
    //
    // THE NAME AND NOT THE PATH, here only: this is one line among eighty, and
    // the whole path is in the Editing section at the
    // foot of the page, which is where somebody who has decided to go and edit
    // it is looking.
    readonly property string undescribed: {
        const file = Compositor.bindsFile;
        return file === ""
            ? "no description"
            : `no description in ${file.split("/").pop()}`;
    }

    // ---------------- What counts as the same keystroke ----------------
    //
    // THE WHOLE CONFLICT FEATURE IS THIS COMPARISON, so it is worth being
    // exact about what is in it and what is deliberately out. It is the
    // `chordId` built on every entry below, and the conflict list is nothing
    // but the entries that share one.
    //
    // IN, because each one changes WHICH EVENT reaches the bind:
    //   submap    -- a submap is a mode. Two binds in different submaps are
    //                never live at the same moment, so they cannot collide.
    //                The empty submap is the root one and is a value like any
    //                other -- and the only one niri has.
    //   the chord -- the modifiers and the key together, as the compositor
    //                facade spells them out, lowercased: a keysym names a
    //                physical key, so `SUPER, S` and `SUPER, s` are one bind
    //                written twice. The modifiers are compared for equality
    //                and not for overlap, which is how the compositor matches
    //                them: SUPER and SUPER + SHIFT are two different
    //                keystrokes and not a near miss.
    //   release   -- the way DOWN and the way UP of one key are two different
    //                events, so a bind on each is a pair and not a clash.
    //                Push-to-talk is exactly that shape -- desktop-tweak
    //                writes `mic open` on the press and `mic close` on the
    //                release of the same key -- and it was the one false
    //                positive this page produced, red, on every Hyprland
    //                machine with `ptt=1`. The flag was not in the facade and
    //                is now; `hyprctl binds -j` had been reporting it all
    //                along.
    //
    // OUT, because they change what a bind DOES once it has already been
    // reached, which is not the question:
    //   locked        -- only says the bind still works over a lock screen. In
    //                    an unlocked session a locked and an unlocked bind on
    //                    the same chord both fire, so this is a conflict and
    //                    leaving the field out is what lets it be seen.
    //   non_consuming -- says the key ALSO goes on to the window. Two binds
    //                    still both fire; it is why a stack can be amber
    //                    rather than red, not why it is a stack.
    //   repeat, mouse -- how it is held or which device pressed it, both
    //                    already implied by the key.
    //
    // TWO BLIND SPOTS, and naming them is part of being able to trust the
    // green line this page prints when it finds nothing:
    //
    //   MODIFIER ORDER. The facade hands the modifiers over already spelled
    //   out -- in a fixed order from Hyprland's modmask, in the order the file
    //   happens to write them from niri's config. `Mod+Shift+E` and
    //   `Shift+Mod+E` in a niri config are one chord and land in two buckets.
    //
    //   catch_all. A bind that swallows every key in its submap collides with
    //   everything there without sharing a key with any of it. There is none
    //   here; when there is, this will not see it.

    // ---------------- The list ----------------

    // EVERY bind, described or not, unlike the cheatsheet: this page answers
    // "what is this chord doing", so the media keys belong here even though they
    // would be noise on a sheet of chords worth memorising.
    readonly property var entries: Keybinds.entries

    // Lowercased once here rather than in the loop that uses it, which runs
    // over every bind on every keystroke typed into the field.
    readonly property string query: filter.text.trim().toLowerCase()

    readonly property int total: root.entries.length
    readonly property int shown: root.groups.reduce((n, group) => n + group.binds.length, 0)

    function groupGlyph(name: string): string {
        return name === Keybinds.undescribedCategory ? Icons.unlabelled : Icons.category(name);
    }

    readonly property var groups: Keybinds.group(root.query === ""
        ? root.entries
        : root.entries.filter(entry => entry.search.indexOf(root.query) >= 0))

    property bool ruleShown: false

    // NOT FILTERED, on purpose: a conflict that the box you are typing in has
    // hidden is a conflict you were not told about. This is the one thing on
    // the page that always speaks about all sixty-odd binds.
    readonly property var conflicts: {
        const buckets = {};
        const order = [];

        for (const entry of root.entries) {
            if (!buckets[entry.chordId]) {
                buckets[entry.chordId] = [];
                order.push(entry.chordId);
            }
            buckets[entry.chordId].push(entry);
        }

        const out = [];
        for (const id of order) {
            const bucket = buckets[id];
            if (bucket.length < 2)
                continue;

            out.push({
                id: id,
                keys: bucket[0].keys,
                submap: bucket[0].submap,
                // A stack of non-consuming binds is one somebody wrote on
                // purpose -- that flag exists to let a key go on being
                // handled -- so it is amber rather than red. Anything else is
                // one keystroke doing two things nobody asked for.
                soft: bucket.every(entry => entry.nonConsuming),
                labels: bucket.map(entry => entry.described ? entry.text : "no description")
            });
        }

        return out;
    }

    // ---------------- Filter ----------------
    FieldRow {
        id: filter

        live: true
        placeholder: "Filter by key or description"

        // The count is the answer to "is that all of them", which is the
        // question a filtered list always raises.
        hint: root.query === "" ? `${root.total} binds` : `${root.shown} of ${root.total}`
    }

    // ---------------- Conflicts ----------------
    //
    // ABOVE THE LIST even when there are none, and the empty state is the
    // point: "nothing shares a chord" is a thing you came here to be told,
    // and a section that only exists when something is wrong is a section
    // nobody knows to look for.
    Section {
        title: "Conflicts"
        // The heading itself carries the verdict, so the answer is legible
        // before a word of it is read.
        glyph: root.conflicts.length > 0 ? Icons.alert : Icons.allClear

        Note {
            tone: root.conflicts.length > 0 ? "critical" : "muted"
            text: {
                if (root.entries.length === 0)
                    return "Reading the binds…";
                if (root.conflicts.length === 0)
                    return "No two binds answer the same keystroke.";
                return root.conflicts.length === 1
                    ? "One keystroke reaches two binds."
                    : `${root.conflicts.length} keystrokes reach more than one bind.`;
            }
        }

        Repeat {
            model: root.conflicts
            key: "id"

            BindRow {
                id: clash

                required property var modelData

                keys: clash.modelData.keys
                label: `Reaches ${clash.modelData.labels.length} binds`
                tone: clash.modelData.soft ? "warning" : "critical"

                // Every colliding bind is named, including the ones with nothing
                // to say for themselves: "no description" IS the finding when a
                // chord you thought was free turns out to be answered by
                // something nobody labelled.
                note: clash.modelData.labels.join("  ·  ")
                    + (clash.modelData.submap === "" ? "" : ` (in submap ${clash.modelData.submap})`)
            }
        }

        // A CLASH THAT WAS AVOIDED, which is still a key that does not do what
        // the theme says it does. desktop-binds never takes a key something else
        // has, so without this line the action would just have no shortcut.
        Repeat {
            model: Actions.skipped

            Note {
                id: refused

                required property var modelData

                tone: "warning"
                text: `The theme wanted ${refused.modelData.key} for “${refused.modelData.action}”, `
                    + `but “${refused.modelData.holder}” already has it. `
                    + `\`desktop-binds set ${refused.modelData.action} <key>\` picks another.`
            }
        }

        // Put away, because it only matters to somebody who doubts the answer.
        Group {
            label: "What counts as the same keystroke"
            collapsible: true
            expanded: root.ruleShown
            onToggled: root.ruleShown = !root.ruleShown

            Note {
                tone: "muted"
                text: "Same submap, same modifiers, same key, same edge. Whether a "
                    + "bind is locked or non-consuming is not part of it: those change "
                    + "what it does after it fires, not whether it fires. The way down "
                    + "and the way up of a key are two events, so a hold-to-talk key, "
                    + "bound on both, is a pair and not a clash."
            }
        }
    }

    // ---------------- Every bind ----------------
    Section {
        title: "Binds"
        glyph: Icons.keyboard

        // THE OTHER HALF OF THE ANSWER, one click away. This list says what is
        // bound; the cheatsheet says what those binds are FOR, laid out by
        // category and readable at a glance. Somebody scrolling this page is
        // already asking the question the sheet answers better.
        //
        // AND IT IS THE ONLY DOOR THAT IS NOT A KEY. Until this button the
        // cheatsheet could be reached one way only -- a chord -- which is a
        // poor arrangement for the one surface whose job is to tell you what
        // the chords are: lose the key and you have lost the way to look it
        // up. That is not hypothetical, it is what happened to the bind on a
        // Spanish layout.
        //
        // CheatsheetState.toggle() and not `qs ipc call`, which is the rule
        // everywhere in this shell: the compositor shells out because it is
        // outside, and everything inside calls the singleton. The exact call
        // the keybind makes, so the button and the key cannot drift.
        //
        // What it costs, written down because it looks like a bug otherwise:
        // the sheet is an overlay layer with exclusive keyboard focus, so it
        // covers this window and takes the keyboard until Escape. The settings
        // window is left open underneath -- it is not one of the surfaces that
        // close each other -- and comes back exactly as it was.
        actionText: "Cheatsheet"
        actionGlyph: Icons.cheatsheet
        onActionTriggered: CheatsheetState.toggle()

        Note {
            visible: root.query !== "" && root.groups.length === 0
            text: `Nothing bound matches “${filter.text.trim()}”.`
        }

        // ONE LONG LIST WITH HEADINGS IN IT, so that the conflicts above and the
        // note on editing below stay within reach: eighty rows written out in
        // full would put a thousand pixels between them.
        Group {
            long: true

            Repeat {
                model: root.groups
                key: "name"

                Group {
                    id: group

                    required property var modelData

                    glyph: root.groupGlyph(group.modelData.name)
                    label: group.modelData.name
                    detail: `${group.modelData.binds.length}`

                    Repeat {
                        model: group.modelData.binds

                        BindRow {
                            id: bind

                            required property var modelData

                            keys: bind.modelData.keys
                            tone: bind.modelData.described ? "normal" : "muted"

                            // A SENTENCE AND NOT A BLANK. An empty cell reads as
                            // a row that failed to load; the point of listing
                            // these is that the key is taken by something with no
                            // name.
                            label: {
                                if (!bind.modelData.described)
                                    return root.undescribed;
                                return bind.modelData.submap === ""
                                    ? bind.modelData.text
                                    : `${bind.modelData.text}  ·  in submap ${bind.modelData.submap}`;
                            }
                        }
                    }
                }
            }
        }
    }

    // ---------------- Where they are edited ----------------
    Section {
        title: "Editing"
        glyph: Icons.info

        Note {
            // THE SAME BUG AS THE ROWS ABOVE, and fixing one without the other
            // would have left the page contradicting itself: eighty rows
            // pointing at config.kdl over a paragraph pointing at
            // hyprland.lua. The file comes from the same place they do.
            //
            // The reason it is a view and not an editor is the file's own
            // header argument rather than the Hyprland one that used to be
            // here. "Hyprland hands out every bind as a Lua callback number"
            // is true and is only true on Hyprland -- under niri the backend
            // reads the config itself and can see exactly what a bind runs, so
            // as a reason for this window not offering to edit them it is the
            // wrong reason on the machine it is being read on. What holds
            // either way is what the file IS.
            text: (Compositor.bindsFile === ""
                    ? "Binds are written in the compositor's own config, and that file "
                    : `Binds are written in ${Compositor.bindsFile}, and that file `)
                + "is where they are changed. This window reads them and never writes "
                + "them: the file is hand-written — prose about why each key sits "
                + "where it does, and loops that turn two lines into twenty binds — "
                + "and a window that generated it would produce a correct list of "
                + "binds while destroying the only record of why they are those binds."
        }
    }

    // ---------------- Reading them ----------------
    //
    // ON EVERY TRIP TO THE PAGE, because what is bound right now is the
    // compositor's answer and not this window's: a `hyprctl reload`, or a save
    // to the niri config, between two visits is exactly what a cached list
    // gets wrong.
    //
    // The theme's own shortcuts are asked for again too, because the note above
    // tells people to change them from a terminal. It writes nothing when the
    // answer is the same.
    onOnScreenChanged: {
        if (root.onScreen) {
            Keybinds.refresh();
            Actions.write();
        }
    }
}
