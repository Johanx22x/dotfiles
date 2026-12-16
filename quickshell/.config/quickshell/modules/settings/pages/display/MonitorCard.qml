// One monitor, as a card: nine facts about it, a line, and the three things
// that can be changed about it -- then the row of actions, and the question that
// replaces them while a change is waiting to be confirmed.
//
// EVERYTHING ABOVE THE LINE IS WHAT IS, EVERYTHING BELOW IT IS WHAT WOULD BE,
// and that separation is the card's whole shape. The facts come from
// `source`, which is a reading of the compositor and is never derived from
// what this card asked for; the controls move `draft`, which reaches the
// compositor only when Apply is pressed and reaches the disk only when Keep is.
//
// IT OWNS NO STATE, deliberately. Every property here is readonly and derived,
// because a card goes away with its monitor: anything it held would be lost to a
// cable pulled halfway through a choice. See DisplayDraft.qml, which is where a
// half-made choice actually lives.

import QtQuick
import qs
import qs.modules.settings.model

Section {
    id: root

    // The monitor this card is about. The page hands it one per monitor.
    required property var mon

    // The readings and the draft, both of which outlive this card.
    required property MonitorSource source
    required property DisplayDraft draft

    // An arrangement is waiting to be confirmed. See `locked`.
    required property bool arrangePending

    readonly property var spec: root.draft.draftOf(root.mon)
    readonly property bool dirty: root.draft.isDirty(root.mon)
    readonly property bool pending: root.draft.pendingName === root.mon.name
    // Locked while ANY monitor is waiting to be confirmed, not only
    // this one. Stacking a second provisional change on top of one
    // that may be about to undo itself is a state with no honest way
    // back.
    //
    // ANY provisional change, not only a mode one: an arrangement is
    // also waiting on a countdown and also about to be undone, and
    // stacking a mode change on top of one is the state this lock
    // exists to make impossible.
    readonly property bool locked: root.draft.pendingName !== "" || root.arrangePending
    // null when this monitor has nothing saved, which is the state
    // every monitor is in until somebody keeps a change.
    readonly property var saved: root.source.savedOf(root.mon)

    readonly property bool isMain: root.source.isMainMonitor(root.mon)
    readonly property bool mainIsChosen: root.source.mainChosen(root.mon)

    glyph: Icons.monitor
    title: Monitors.monitorTitle(root.mon)

    // ---------------- What it is ----------------
    Reading {
        label: "Connector"
        value: root.mon.name ?? ""
    }

    // The full EDID string, verbatim, and it is worth being able to
    // read it off the screen rather than out of a terminal: it is the
    // name every rule in the compositor's own config matches on, and
    // the two compositors do not spell it the same way -- Hyprland
    // normalises the manufacturer and niri does not.
    //
    // Which is also why this row shows what THIS session reports and
    // never a string derived from the other one. `desktop-monitors list`
    // is the same answer in a terminal.
    Reading {
        label: "Description"
        value: root.mon.description ?? ""
    }

    Reading {
        label: "Resolution"
        value: `${root.mon.width} × ${root.mon.height}`
    }

    Reading {
        label: "Refresh"
        value: `${(root.mon.refreshRate ?? 0).toFixed(2)} Hz`
    }

    Reading {
        label: "Scale"
        value: (root.mon.scale ?? 1).toFixed(2)
    }

    Reading {
        label: "Rotation"
        value: Monitors.transformLabel(root.mon.transform ?? 0)
    }

    Reading {
        label: "Position"
        value: `${root.mon.x}, ${root.mon.y}`
    }

    Reading {
        label: "Focus"
        value: root.mon.focused ? "has the keyboard" : "—"
        tone: root.mon.focused ? "good" : "muted"
    }

    // WHERE THE SHELL LIVES, and it distinguishes chosen from worked
    // out. Both are "yes" to the question the bar answers, and they
    // behave differently the moment a monitor is unplugged or rotated:
    // an automatic pick moves, a chosen one waits for its screen to
    // come back. Somebody surprised by the bar moving is reading this
    // row to find out which of the two they have.
    Reading {
        label: "Main monitor"
        value: root.isMain ? (root.mainIsChosen ? "yes — chosen" : "yes — picked automatically") : "—"
        tone: root.isMain ? "good" : "muted"
    }

    // WHAT IS ON DISK, and it is a seventh fact about this monitor
    // rather than a repeat of the six above it. The two disagree
    // whenever something changed the mode since it was saved -- a
    // reload has not happened yet, or a rule elsewhere won -- and that
    // disagreement is the only thing on this page that can show it.
    // Absent, and not "none", when nothing is saved: a row saying "no
    // override" on all six monitors on a machine that has never used
    // this feature is six lines of nothing.
    Reading {
        visible: root.saved !== null
        label: "Saved override"
        value: root.saved ? Monitors.savedLabel(root.saved) : ""
    }

    // Everything over this line is what IS, everything under it is what WOULD BE.
    Divider {}

    // ---------------- What it would be ----------------
    CycleRow {
        glyph: Icons.arrowExpand
        label: "Mode"
        value: Monitors.modeLabel(root.spec.mode)
        enabled: !root.locked

        // WRAPS RATHER THAN CLAMPS. Nothing is applied by stepping --
        // this only moves a draft -- so running off the end costs
        // nothing, and the main panel offers 29 modes: a button that
        // goes dead at the top of that list is a control that looks
        // broken long before it is understood.
        onStepped: delta => {
            const modes = Monitors.modeList(root.mon);
            const at = modes.indexOf(root.spec.mode);
            const next = (at + delta + modes.length) % modes.length;
            root.draft.setDraft(root.mon, { mode: modes[next] });
        }
    }

    CycleRow {
        glyph: Icons.relativeScale
        label: "Scale"
        value: root.spec.scale.toFixed(2)
        enabled: !root.locked

        onStepped: delta => {
            const scales = Monitors.scaleList(root.mon);
            let at = scales.findIndex(s => Math.abs(s - root.spec.scale) < 0.001);
            if (at < 0)
                at = 0;
            const next = (at + delta + scales.length) % scales.length;
            root.draft.setDraft(root.mon, { scale: scales[next] });
        }
    }

    // Rotation is a choice and not a cycle, because it has four options that
    // everyone already knows the names of and no order worth stepping through --
    // going from 0° to 270° should be one click, not three.
    ChoiceRow {
        glyph: Icons.screenRotation
        label: "Rotation"
        enabled: !root.locked

        // 4-7 (the flipped ones) are absent on purpose: nothing on this desk
        // wants a mirrored output. Nothing is selected when the live transform
        // is one of them, which is honest: none of these four is what the
        // monitor is doing.
        options: [
            { value: 0, label: "0°" },
            { value: 1, label: "90°" },
            { value: 2, label: "180°" },
            { value: 3, label: "270°" }
        ]
        value: root.spec.transform

        onChosen: value => root.draft.setDraft(root.mon, { transform: value })
    }

    // ONLY WHEN IT IS ABOUT TO HAPPEN. See the header: Screens.qml
    // gives the bar to the largest landscape screen, so turning the
    // big monitor on its side moves the whole shell to the other one.
    // A permanent note saying so would be skipped by the third visit;
    // this one appears exactly when the draft would cause it.
    Note {
        visible: (root.spec.transform === 1 || root.spec.transform === 3)
            && (root.mon.transform ?? 0) !== 1 && (root.mon.transform ?? 0) !== 3

        text: "Portrait makes this screen taller than it is wide. "
            + "The bar, the launcher and the notifications go to the largest landscape screen, "
            + "so they will move to the other monitor."
        tone: "warning"
    }

    // ---------------- Actions ----------------
    ButtonsRow {
        visible: !root.pending

        buttons: {
            const copied = root.draft.copiedFor === root.mon.name;
            const out = [
                {
                    id: "apply",
                    text: "Apply",
                    glyph: Icons.monitor,
                    filled: true,
                    enabled: root.dirty && !root.locked
                },
                {
                    id: "discard",
                    text: "Discard",
                    glyph: Icons.close,
                    enabled: root.dirty && !root.locked
                }
            ];

            // Keep writes the generated file; this puts the same block on the
            // clipboard for the hand-written one, which is in git. Promoting a
            // value from the first to the second is a thing to want, and it is
            // not a thing a settings window should do by itself -- see the
            // page's header.
            //
            // NOT gated on `dirty`, unlike the two above: copying the block for
            // a monitor exactly as it is now is the whole point on the day you
            // want to write the current setup into the tracked config without
            // changing anything first.
            //
            // LEFT OUT WHERE THERE IS NOWHERE TO PASTE IT. Under niri the
            // generated file is the ONLY declaration of an output, so this block
            // would have no destination -- and the one place somebody would try,
            // config.kdl, is the place that shadows the generated file and kills
            // this page.
            if (Compositor.can("monitorConfigCopy"))
                out.push({
                    id: "copy",
                    text: copied ? "Copied" : "Copy config",
                    glyph: copied ? Icons.check : Icons.clipboard
                });

            // Moving the shell here, or letting the rule pick again. Left out on
            // a single-monitor machine: with one screen it is already the main
            // one.
            //
            // NOT LOCKED BY `root.locked`, unlike the mode controls. That lock is
            // about provisional changes a countdown is about to undo, and nothing
            // here can leave a screen black, so there is nothing to confirm and
            // nothing to revert.
            if (Screens.all.length > 1)
                out.push({
                    id: "main",
                    text: root.mainIsChosen ? "Unset main" : "Make main",
                    glyph: root.mainIsChosen ? Icons.restore : Icons.monitor,
                    enabled: !root.source.settingMain
                        && (root.mainIsChosen || !root.isMain || Config.mainMonitor !== "")
                });

            // LEFT OUT AND NOT DIMMED: a disabled button says "not now", and this
            // one would be saying "not until you save something", which on a
            // machine that never has is a dead button forever. It is last, so its
            // coming and going moves nothing that was already there.
            if (root.saved !== null)
                out.push({
                    id: "forget",
                    text: "Forget saved",
                    glyph: Icons.restore,
                    enabled: !root.locked && !root.source.forgetting
                });

            return out;
        }

        onPressed: id => {
            switch (id) {
            case "apply":
                root.draft.commit(root.mon);
                break;
            case "discard":
                root.draft.clearDraft(root.mon.name);
                break;
            case "copy":
                root.draft.copyConfig(root.mon);
                break;
            case "main":
                if (root.mainIsChosen)
                    root.source.clearMain(root.mon);
                else
                    root.source.makeMain(root.mon);
                break;
            case "forget":
                root.source.forget(root.mon);
                break;
            }
        }
    }

    // What the main-monitor write left behind, in the script's words.
    // The shell half of that click is already visible -- the bar moved
    // as it was pressed -- so anything worth printing here is about the
    // compositor half, which is the half that may be waiting on a
    // reload.
    Note {
        visible: root.source.mainNoticeFor === root.mon.name && root.source.mainNotice !== ""

        text: root.source.mainNotice
        tone: "warning"
    }

    // THE SCRIPT'S OWN WORDS, printed verbatim under the monitor they
    // were about. `forget` rewrites the generated file and deliberately
    // applies nothing, so at this instant the file and the screen
    // disagree -- and what settles them is not the same on both flavors.
    // Shown rather than paraphrased so there is one copy of that
    // sentence, in the script that knows it.
    Note {
        visible: root.source.forgetNoticeFor === root.mon.name && root.source.forgetNotice !== ""

        text: root.source.forgetNotice
        // Not an error, but a state that ends when you do the thing it asks.
        tone: "warning"
    }

    // ---------------- The way back ----------------
    //
    // SILENCE UNDOES. The dangerous thing has ALREADY happened by the time this
    // appears: the mode is live, and what the click buys is permission to keep
    // it and to write it down.
    //
    // THE SECONDS ARE A READING. The revert timer is DisplayDraft's, bound to the
    // pending state and not to this being visible, because the case it exists for
    // is the one where the screen went black and nobody is looking at this page
    // at all.
    PendingRow {
        visible: root.pending

        question: "Keep this display setting?"
        seconds: root.draft.secondsLeft

        onKept: root.draft.keep()
        onReverted: root.draft.revert()
    }
}
