// What ./install.sh check found, and the one button that catches this machine
// up on the half of it that needs no password.
//
// THE TABLE IS A REPORT AND NOT A SET OF INTENTIONS, which is the decision
// that shapes this page. The terminal menu has a box beside every unit,
// because a run there is a plan being made -- its own comment opens with "THE
// BOX AND THE WORK ARE NOT THE SAME QUESTION". Here the two questions are
// separated by being in different sections instead of by a note explaining
// them: the units are a reading of the machine, the packs below are the
// choices, and nothing in the first list is a control.
//
// The profile is still obeyed. A unit turned off in the terminal menu stays
// off here -- it is simply not something this window offers to turn off, and a
// row that reports a state is not the place to change what a machine wants.
//
// WHY THERE ARE TWO BUTTONS AND NOT ONE. The privilege rule lives in
// InstallerState and its long note is there; what shows up on this page is its
// consequence. Units that write into $HOME run here, in this session, as the
// person sitting at it. Units that install packages or change a login shell
// need a password, and a password needs somewhere to be typed -- so those open
// a terminal running the same command a person would have typed themselves.
// One button that did both would have to pick one of those two worlds, and
// either choice is a lie about half the list.
//
// WHAT THIS PAGE CANNOT DO, and why it no longer says so on itself. A first
// install is still a terminal: a fresh clone has no desktop to draw this on.
// That is not the case anybody was complaining about -- the complaint was
// about the second time onward, and every time after that -- but a page
// offering to set a machine up would be promising something it cannot reach.
// That used to be a "Limits" section at the bottom, three paragraphs of it,
// and it was cut: nobody who is looking at this page needs to be told what a
// page they cannot see cannot do. The README states it where somebody with no
// desktop yet can actually read it, which is a terminal.
//
// THE PROSE THAT WAS ON THIS PAGE IS NOW IN THESE COMMENTS, which is the other
// half of the same cut. Every paragraph below explaining a boundary -- the
// privilege split, what a pack is, what the profile is -- was once drawn on
// screen. The reasoning is worth keeping and the wall of text was not, so it
// moved to where the person who needs it is already reading.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.installer
import qs.modules.settings.model

Page {
    id: root

    title: "Updates"
    glyph: Icons.update
    keywords: ["update", "updates", "install", "installer", "packages",
        "optional", "packs", "gaming", "apps", "neovim", "hardware",
        "symlinks", "stow", "drift", "check", "behind", "out of date",
        "profile", "sudo", "terminal", "compositor", "hyprland", "niri"]

    // WHERE THIS PAGE LANDED IN THE LIST, told to the singleton so the bar widget
    // can open it. Pages that do not apply to this machine are left out, so the
    // number moves with the compositor. Nothing writes it down; this reports it.
    onIndexChanged: InstallerState.registerPage(root.index)

    onOnScreenChanged: {
        if (root.onScreen) {
            InstallerState.checkIfStale();
            InstallerState.measureOriginIfStale();
        }
    }

    // ---------------- Vocabulary ----------------
    //
    // `ok`, `missing`, `drift` and `na` are the engine's own vocabulary -- they
    // appear in the check table, in the README and in this repository's commit
    // messages -- so the WORD is shown and not an icon: a page that renamed them
    // into pictures would be a fourth vocabulary for the same four answers.
    //
    // "n/a" and not "na": the CLI prints a column, this prints a word in a
    // sentence, and "na" reads as an abbreviation nobody expands the first time.
    function stateWord(kind: string): string {
        return kind === "na" ? "n/a" : kind;
    }

    // The CLI table's colours, which the verdict below and the bar widget use as
    // well. Three frontends over one engine should not disagree about what a state
    // looks like.
    function stateTone(kind: string): string {
        switch (kind) {
        case "ok":      return "good";
        case "missing": return "warning";
        case "drift":   return "critical";
        default:        return "muted";
        }
    }

    // ---------------- What the machine says ----------------

    // The word for the distance to origin, which is the SECOND of the two things
    // people mean by "updates". "Up to date" in the title means this machine
    // matches the checkout on disk. It says nothing about whether the checkout
    // still matches origin, and that gap is a real one somebody walked into: merge
    // two pull requests, press Check again, watch nothing happen -- correctly,
    // because nothing on this machine had changed.
    readonly property string originText: {
        switch (InstallerState.originState) {
        case "synced":
            return "Up to date with origin";
        case "behind":
            return InstallerState.behindOrigin === 1
                ? "1 commit behind origin"
                : `${InstallerState.behindOrigin} commits behind origin`;
        // Ahead is not a problem and is not offered a fix. It is
        // this repository's ordinary state between opening a pull
        // request and its merge, and a page that nagged about it
        // would be nagging about work in progress.
        case "ahead":
            return InstallerState.aheadOfOrigin === 1
                ? "1 commit ahead of origin — nothing to pull"
                : `${InstallerState.aheadOfOrigin} commits ahead of origin — nothing to pull`;
        case "diverged":
            return `${InstallerState.behindOrigin} behind and `
                + `${InstallerState.aheadOfOrigin} ahead — a pull will not `
                + "fast-forward until that is sorted out";
        case "detached":
            return "Detached HEAD — no branch here to pull into";
        case "no-upstream":
            return "This branch tracks nothing, so there is no origin to compare with";
        case "unreachable":
            return "Could not reach origin, so the distance to it is unknown";
        default:
            return "";
        }
    }

    // THE ANSWER, AND THE ONE CONTROL THAT ASKS FOR IT AGAIN. Everything below
    // this is detail: which units, which packs, what to press.
    //
    // NOTHING RUNS THE CHECK ON A TIMER, which is why this button exists at
    // all rather than a timestamp. `./install.sh check` costs about three
    // seconds whether it is run from here or typed, and a machine that falls
    // behind a few times a week does not repay spending them on a poll. It
    // runs when this page comes on screen -- see onOnScreenChanged above --
    // and when somebody presses this.
    StatusCard {
        glyph: Icons.update
        busy: InstallerState.checking || InstallerState.measuring

        // `drift` outranks `missing`, because something that is there and wrong is
        // worse news than something not there yet.
        tone: {
            if (!InstallerState.repoKnown || InstallerState.checkError !== "")
                return "critical";
            if (!InstallerState.ready)
                return "muted";
            return root.stateTone(InstallerState.outstanding === 0 ? "ok"
                : InstallerState.worst === "drift" ? "drift" : "missing");
        }

        title: {
            if (!InstallerState.repoKnown)
                return "No clone found";
            if (InstallerState.checkError !== "")
                return "The check did not finish";
            if (!InstallerState.ready)
                return "Not checked yet";
            if (InstallerState.outstanding === 0)
                return "Up to date";

            return InstallerState.outstanding === 1
                ? "1 unit needs attention"
                : `${InstallerState.outstanding} units need attention`;
        }

        lines: {
            const out = [];

            // A warning for the two states a person can do something about, the
            // same as `missing`: being behind origin is the same kind of news as
            // a unit not being installed yet.
            if (root.originText !== "")
                out.push({
                    text: root.originText,
                    tone: InstallerState.originState === "behind"
                        || InstallerState.originState === "diverged" ? "warning" : "muted"
                });

            // Only when something has gone wrong that the title cannot carry on
            // its own.
            if (!InstallerState.repoKnown)
                out.push({
                    text: "This shell was started from a path with no install.sh "
                        + "above it, so there is nothing here to drive. Everything "
                        + "else in this window still works.",
                    tone: "muted"
                });
            else if (InstallerState.checkError !== "")
                out.push({ text: InstallerState.checkError, tone: "muted" });

            return out;
        }

        // "Check again" is a lie the first time, and the first time is the whole
        // of every session until this runs.
        actionText: InstallerState.checking || InstallerState.measuring ? "Checking…"
            : InstallerState.ready ? "Check again"
            : "Check now"
        actionGlyph: Icons.refresh
        actionEnabled: InstallerState.repoKnown
            && !InstallerState.checking && !InstallerState.measuring

        // ONE PRESS ANSWERS BOTH QUESTIONS. Somebody who merges something and
        // comes here to press this means "is there anything new", not "re-run one
        // of the two commands that could tell me".
        onTriggered: {
            InstallerState.check();
            InstallerState.measureOrigin();
        }
    }

    // ---------------- The table ----------------

    // A ROW EXPLAINS ITSELF IN ITS OWN WORDS, which is why nothing here adds
    // to it. Every unit writes its own note and this page prints that note
    // unedited: the code that found the problem is the only thing that knows
    // what the problem is.
    //
    // This section briefly carried a paragraph about `etc`, the one unit that
    // reported and never wrote -- always `na`, never outstanding, absent from
    // both apply lists. That unit has since been dropped and system/ is
    // documentation now, so the paragraph went with it. It is left recorded
    // here only because "why is there a row nothing offers to fix" is a
    // reasonable question to have about this table, and the answer today is
    // that there is no such row.
    Section {
        glyph: Icons.packages
        title: "What the check found"

        Repeat {
            model: InstallerState.units
            key: "id"

            ListRow {
                id: unitRow

                required property var modelData

                // A reading of the machine, and nothing to click.
                interactive: false

                badge: root.stateWord(unitRow.modelData.kind ?? "")
                badgeTone: root.stateTone(unitRow.modelData.kind ?? "")

                // THE TITLE ALONE, without the unit's id. The id is what you type
                // after `./install.sh apply`, and the two hand-off rows below
                // print that exact command, ids and all: the id belongs next to
                // the command, not next to the state.
                label: unitRow.modelData.title ?? ""

                // The unit's own sentence, unedited: it was written by the code
                // that found the problem.
                detail: unitRow.modelData.note ?? ""
            }
        }

        // The empty state, which is also the first fifteen seconds of every
        // session: the check has not run yet.
        Note {
            visible: !InstallerState.ready
            tone: "muted"
            text: InstallerState.repoKnown
                ? "Nothing read yet. The first check of a session runs a "
                  + "quarter of a minute in, so that it is not competing with "
                  + "the desktop coming up."
                : "There is nothing to read: no clone was found above this "
                  + "shell's own files."
        }
    }

    // ---------------- Doing something about it ----------------

    Section {
        glyph: Icons.terminal
        title: "Bringing it up to date"

        // THE SPLIT IS IN THE TWO LABELS AND NOT IN A NOTE ABOVE THEM. There
        // was a paragraph here saying that units writing into $HOME run in
        // this session and units needing a password open a terminal, that
        // this shell never asks for a password and never runs anything as
        // root. All of that is still true and none of it needed a paragraph:
        // two buttons that say "what needs no password" and "what needs a
        // password" draw the same line in eight words, and the reason the
        // line exists at all is at the top of this file under WHY THERE ARE
        // TWO BUTTONS AND NOT ONE.
        //
        // The guarantee that went with it -- no password is ever typed into
        // this shell and nothing here runs as root -- is not a claim a label
        // can carry, and it is not this page's to make either: it falls out
        // of the privilege split in InstallerState, whose own note lists the
        // six units and the grep that found them.
        // THE ONE SOMEBODY ASKED FOR. The complaint that started all of this
        // was having to reproduce the whole sequence by hand every time an
        // update landed -- read the README, remember the pull, remember which
        // mode of the installer was the right one. This is that sequence,
        // behind one press.
        //
        // IT IS FIRST because it is the outer of the two loops: taking what
        // origin has can change what the units below are even measured
        // against, so a person working down this section in order does the
        // thing that moves the checkout before the things that move the
        // machine. The whole reasoning for why it must run in a terminal, why
        // it is `update --pull`, and what waits for what afterwards is in
        // InstallerState beside the script it builds.
        // ONE GRAMMAR FOR ALL THREE ROWS, and it is load-bearing now that the
        // paragraph that used to explain them is gone. Every label is
        // "<verb> <what>, <where>", and the where is never left to the
        // description: with the prose cut, a reader who only scans the bold
        // line has to be able to tell which of these runs in this window and
        // which opens a terminal, because that is the one difference between
        // them that matters before pressing anything. The two Apply rows are
        // deliberately identical up to "no": they are the same act on the two
        // halves of the same list.
        ActionRow {
            glyph: Icons.terminal
            label: "Take what origin has, in a terminal"
            description: {
                switch (InstallerState.originState) {
                case "synced":
                    return "Nothing to pull — this checkout matches origin.";
                case "ahead":
                    return "Nothing to pull — this checkout is ahead of origin.";
                case "detached":
                    return "There is no branch checked out to pull into.";
                case "no-upstream":
                    return "This branch tracks no remote branch.";
                default:
                    // The command, as it will appear in that terminal, for the
                    // same reason the two rows below print theirs: somebody
                    // who would rather type it should not have to guess what
                    // this window is about to run on their behalf.
                    return "./install.sh update --pull, then a reload of the "
                        + "compositor and a restart of this shell.";
                }
            }

            // The caption says what the run does rather than repeating the
            // label's "in a terminal". Two buttons both captioned "Open a
            // terminal", one live and one greyed, was the page's own way of
            // making its only two hand-offs look interchangeable.
            actionText: "Pull and update"
            actionGlyph: Icons.terminal
            // Offered in every state except the two where there is provably
            // nothing to fetch. `diverged` is deliberately still offered: the
            // pull will refuse, and it will say why in a terminal that stays
            // open, which is a better answer than a button greyed out for
            // reasons the page would then have to explain.
            actionEnabled: InstallerState.repoKnown
                && InstallerState.originState !== "synced"
                && InstallerState.originState !== "ahead"
                && InstallerState.originState !== "detached"
                && InstallerState.originState !== "no-upstream"
            onTriggered: InstallerState.takeUpdate()
        }

        ActionRow {
            glyph: Icons.update
            label: "Apply what needs no password, in this window"
            description: InstallerState.runnableNow.length === 0
                ? "Nothing outstanding on this side."
                : `./install.sh apply ${InstallerState.runnableNow.join(" ")}`

            actionText: InstallerState.applying ? "Running…" : "Apply"
            actionEnabled: !InstallerState.applying && InstallerState.runnableNow.length > 0
            onTriggered: InstallerState.applyHere()
        }

        ActionRow {
            glyph: Icons.terminal
            label: "Apply what needs a password, in a terminal"
            description: InstallerState.runnableInTerminal.length === 0
                ? "Nothing outstanding needs a password."
                : `./install.sh apply ${InstallerState.runnableInTerminal.join(" ")}`

            actionText: "Open a terminal"
            actionGlyph: Icons.terminal
            actionEnabled: InstallerState.runnableInTerminal.length > 0
            onTriggered: InstallerState.handOff(InstallerState.runnableInTerminal)
        }

        // WHAT IT SAID, IN THE WINDOW THAT ASKED. A settings page that runs a
        // command and shows only whether it worked is a page somebody has to
        // leave in order to find out what happened -- and what happened is
        // often the whole answer: which package would not build, which file
        // was in the way.
        //
        // Long: a stow run over fifteen packages prints a lot of lines.
        LogView {
            visible: InstallerState.log !== ""
            text: InstallerState.log
        }
    }

    // ---------------- The compositor ----------------

    // THE CHOICE THAT WAS MISSING FROM THIS PAGE, and from everywhere else a
    // person could reach after the first run. The packs below have had a
    // switch here since the page existed; the compositor, which decides which
    // package list and which stow package the whole table is measured
    // against, was asked once at the first `./install.sh` and never offered
    // again -- so a machine set up as Hyprland could not become a Hyprland and
    // niri machine without knowing about `--compositor=both` or editing the
    // profile by hand. The terminal menu asks again now, with the recorded
    // answer preselected, and this row is the same question in this window.
    //
    // A ChoiceRow and not three switches: the three answers are one closed
    // set, exactly one of them is true, and "hyprland off, niri off" is not a
    // state the installer has a word for.
    //
    // IT SITS ABOVE THE PACKS AND BELOW THE BUTTONS, because that is the order
    // things happen in. Change it here, the table re-reads itself against the
    // new answer, and the two Apply rows above fill with what the second
    // compositor needs -- packages and the patched AUR build in a terminal,
    // the stow package in this window. Nothing on this row installs anything;
    // it changes what the machine wants, and the rows that act on wants are
    // the ones that already exist.
    Section {
        glyph: Icons.display
        title: "Compositor"

        ChoiceRow {
            glyph: Icons.display
            label: "Sessions this machine has"
            options: ["hyprland", "niri", "both"]
            value: InstallerState.compositor
            onChosen: value => InstallerState.setCompositor(value)

            hint: "Which of the two sessions the installer sets up. Both is "
                + "a real answer: the two touch different directories and "
                + "appear separately in the display manager, so the second "
                + "one can be tried without dismantling the first."
        }

        // THE ASYMMETRY, said where the row is. Adding a compositor turns
        // into rows above that install it; taking one away turns into
        // nothing, because the engine only ever adds -- no unit uninstalls a
        // package, and the symlinks sweep removes a link only when its file
        // has left the repository. A person choosing "hyprland" on a "both"
        // machine and expecting niri to go should hear that from the page,
        // not work it out from the check table staying quiet.
        Note {
            text: "Adding a compositor puts its packages and configuration "
                + "in the table above, ready to apply. Taking one away "
                + "removes nothing: the packages stay installed and the "
                + "session stays in the display manager."
        }
    }

    // ---------------- The packs ----------------

    // ONE PROFILE, TWO WAYS OF WRITING IT. Ticking a pack here writes
    // ${XDG_STATE_HOME}/dotfiles-profile, which is the same file
    // `./install.sh update` reads and the terminal menu writes. The window
    // and the terminal are two ways of saying the same thing, not two places
    // to say it -- which is the reason nothing on this page keeps a
    // preference of its own, and the reason a pack ticked here is still
    // ticked at a terminal tomorrow.
    Section {
        glyph: Icons.packages
        title: "Optional packs"

        // WHAT "OPTIONAL" MEANS HERE, which was a note on the page and is a
        // comment now. Nothing in these lists is needed for the desktop to
        // come up: that is the whole line between packages/required and
        // packages/optional, and it is the reason this section is a set of
        // choices while the table above is a reading.
        //
        // WHY A PACK OPENS. A pack is one box and most people will only ever
        // want the box. The drill-down is for the case no set of packs
        // somebody else drew can cover -- "gaming, but not Steam" -- and it
        // is a second control precisely so that looking inside a pack is not
        // the same act as turning it on.
        Repeat {
            model: InstallerState.groups
            key: "name"

            Group {
                id: pack

                required property var modelData

                property bool open: false

                ToggleRow {
                    glyph: Icons.packages
                    // "1 packages" is the kind of thing that makes a window
                    // look generated. `laptop` holds exactly one.
                    label: pack.modelData.packages.length === 1
                        ? `${pack.modelData.name} — 1 package`
                        : `${pack.modelData.name} — ${pack.modelData.packages.length} packages`

                    // The first line of the pack's own list file. See
                    // pkg_list_summary.
                    description: pack.modelData.summary ?? ""

                    checked: InstallerState.groupWanted(pack.modelData.name)
                    onToggled: value => InstallerState.setGroupWanted(pack.modelData.name, value)
                }

                Group {
                    // The count is the reason to open it: a pack whose packages
                    // all agree with it needs no visit, and a pack that disagrees
                    // is exactly the one somebody wants to look at.
                    label: {
                        const chosen = InstallerState.pkgWantedCount(pack.modelData);
                        const total = pack.modelData.packages.length;

                        if (pack.open)
                            return "Close";

                        return chosen === total ? "All of them — pick them one at a time"
                            : chosen === 0 ? "None of them — pick them one at a time"
                            : `${chosen} of ${total} — pick them one at a time`;
                    }

                    long: true
                    collapsible: true
                    expanded: pack.open
                    onToggled: pack.open = !pack.open

                    Repeat {
                        // Empty while it is closed: a pack can hold ninety.
                        model: pack.open ? pack.modelData.packages : []

                        ListRow {
                            id: pkgRow

                            required property string modelData

                            readonly property bool wanted: InstallerState.pkgWanted(pack.modelData.name, pkgRow.modelData)

                            compact: true
                            glyph: pkgRow.wanted ? Icons.checkboxOn : Icons.checkboxOff
                            label: pkgRow.modelData
                            selected: pkgRow.wanted

                            onChosen: InstallerState.setPkgWanted(pack.modelData.name, pkgRow.modelData, !pkgRow.wanted)
                        }
                    }
                }
            }
        }

        // THE ONE COMBINATION THAT LOOKS LIKE A BUG AND IS NOT. The packs are
        // installed by the `optional` unit, and a unit can be turned off in
        // the terminal menu -- at which point ticking a pack here writes a
        // preference that `update` will read and then skip. Nothing else on
        // this page would say so.
        Note {
            visible: !InstallerState.unitWanted("optional")
            tone: "warning"
            text: "The `optional` unit is switched off in the profile, so "
                + "nothing here will be installed until it is switched back "
                + "on — run ./install.sh and tick it."
        }
    }
}
