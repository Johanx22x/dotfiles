// The arrangement: where each screen sits relative to the others, dragged on a
// map rather than typed as coordinates.
//
// THE PAGE HEADER USED TO REFUSE THIS OUTRIGHT, on the grounds that moving one
// monitor rearranges the desktop under every window and undoing that is a
// second monitor's problem -- and that argument does not survive contact with
// the actual failure: a position is not a mode. Every screen keeps drawing
// whatever happens, the mistake is visible the moment the pointer refuses to
// cross where you expected, and the countdown here undoes it in the same ten
// seconds a mode change gets. What made it worth reversing is that this is
// precisely the setting nobody can compute in their head: "1080x240" is a fact
// about a portrait panel's height and half the difference between two
// monitors, and typing it is not how anyone thinks about which screen is on the
// left.
//
// THE MAP IS THE DRAFT. Dragging writes logical coordinates into arrangeDraft
// and nothing reaches the compositor until Apply, which is the same shape the
// mode controls use -- and the reason the screens on it move under the pointer
// while nothing on the desk does. The theme draws it, at its own scale, and asks
// for a move; where a screen ends up is decided here.
//
// SEPARATE PENDING STATE FROM THE MODE CHANGES, not a generalisation of it, and
// that is why this state lives in this file and not in DisplayDraft.qml. That
// state is one monitor, one spec, one revert, and it is the code path that can
// leave somebody looking at a black screen; growing it into a list to carry
// this feature would have put an arrangement's weight on the one part of this
// page that must not be wrong. The two lock each other out instead: this
// section is disabled while a mode is waiting to be confirmed, which is what
// `modePending` is for, and every monitor card is locked while an arrangement
// is, which is what `pending` is for.

import Quickshell.Io
import QtQuick
import qs
import qs.modules.settings.model

Section {
    id: root

    // Where the monitors come from, and where an applied arrangement has to be
    // read back afterwards.
    required property MonitorSource source

    // The same number the mode countdown uses. The page owns it; see there.
    required property int revertAfter

    // A mode change is waiting to be confirmed somewhere on the page.
    required property bool modePending

    // An arrangement is. The cards read this to lock themselves.
    readonly property bool pending: root.arrangePending !== null

    // Nothing to arrange with one screen: its position is 0,0 and the map
    // would be a single rectangle that cannot be dragged anywhere.
    visible: root.source.monitors.length > 1

    glyph: Icons.monitor
    title: "Arrangement"

    // ---------------- The map's own state ----------------

    // Dragging writes here; see the header.
    property var arrangeDraft: ({})

    // The specs that went out, with what they replaced, so the countdown has
    // something to put back. Null when nothing is provisional.
    property var arrangePending: null
    property int arrangeSeconds: 0

    // WHAT THE MONITOR TAKES UP ON THE DESKTOP, which is not `width` and
    // `height`. Those are the mode -- the pixels the panel is being driven at
    // -- and the desktop is laid out in logical pixels: the mode divided by
    // the scale, and then TURNED ON ITS SIDE for an odd transform. The
    // secondary panel here is a 1920x1080 mode at transform 3, which occupies
    // 1080x1920, and that 1080 is where the main monitor's x = 1080 comes
    // from. Get this wrong and every rectangle on the map is the right size
    // for a screen nobody has.
    function logicalSize(mon: var): var {
        const scale = (mon.scale ?? 1) || 1;
        const w = (mon.width ?? 0) / scale;
        const h = (mon.height ?? 0) / scale;

        return ((mon.transform ?? 0) % 2) === 1 ? { w: h, h: w } : { w: w, h: h };
    }

    function arrangedPosition(mon: var): var {
        return root.arrangeDraft[mon.name] ?? { x: mon.x ?? 0, y: mon.y ?? 0 };
    }

    // A NEW OBJECT, for the reason DisplayDraft.setDraft gives: assigning into the
    // map in place emits no change signal and the map would move nothing.
    function setArranged(name: string, x: real, y: real): void {
        const next = Object.assign({}, root.arrangeDraft);
        next[name] = { x: Math.round(x), y: Math.round(y) };
        root.arrangeDraft = next;
    }

    readonly property bool arrangeDirty: {
        for (const mon of root.source.monitors) {
            const at = root.arrangedPosition(mon);
            if (at.x !== (mon.x ?? 0) || at.y !== (mon.y ?? 0))
                return true;
        }
        return false;
    }

    // Two screens claiming the same desktop coordinates. Neither compositor
    // refuses it and it is occasionally even deliberate, so this warns rather
    // than refuses -- but it is almost always a drag that was let go early, and the
    // symptom (a pointer that vanishes into a region drawn twice) is not one
    // anybody diagnoses from the desk.
    readonly property bool arrangeOverlaps: {
        const all = root.source.monitors;

        for (let i = 0; i < all.length; i++) {
            for (let j = i + 1; j < all.length; j++) {
                const a = root.arrangedPosition(all[i]);
                const as = root.logicalSize(all[i]);
                const b = root.arrangedPosition(all[j]);
                const bs = root.logicalSize(all[j]);

                if (a.x < b.x + bs.w && b.x < a.x + as.w
                    && a.y < b.y + bs.h && b.y < a.y + as.h)
                    return true;
            }
        }

        return false;
    }

    // Edge magnetism, and it is what makes this usable with a mouse: the
    // difference between "next to" and "next to, give or take four pixels" is
    // invisible on a map two hundred pixels wide and is a four-pixel dead
    // stripe the pointer cannot cross on the desk.
    //
    // Four candidates per axis per neighbour -- flush after it, flush before
    // it, and the two ways of lining up an edge -- and the nearest one inside
    // the tolerance wins. The tolerance is given in LOGICAL pixels by the
    // caller, converted from a distance in map pixels, so it means the same
    // thing on screen whatever the zoom.
    function snapPosition(mon: var, x: real, y: real, tolerance: real): var {
        const size = root.logicalSize(mon);

        let bestX = x;
        let bestY = y;
        let nearestX = tolerance;
        let nearestY = tolerance;

        for (const other of root.source.monitors) {
            if (other.name === mon.name)
                continue;

            const at = root.arrangedPosition(other);
            const os = root.logicalSize(other);

            for (const candidate of [at.x + os.w, at.x - size.w, at.x, at.x + os.w - size.w]) {
                const distance = Math.abs(candidate - x);
                if (distance < nearestX) {
                    nearestX = distance;
                    bestX = candidate;
                }
            }

            for (const candidate of [at.y + os.h, at.y - size.h, at.y, at.y + os.h - size.h]) {
                const distance = Math.abs(candidate - y);
                if (distance < nearestY) {
                    nearestY = distance;
                    bestY = candidate;
                }
            }
        }

        return { x: bestX, y: bestY };
    }

    // The whole layout pulled back so its top-left corner is 0,0.
    //
    // Both compositors take negative coordinates and this is not about either
    // refusing them. It is about the numbers a person reads afterwards: the
    // monitor block in the hand-written config, the Position row on every card
    // and every example in either wiki are written from an origin, and a desktop
    // whose left edge is at -1080 makes every one of those a subtraction. Run after each drag, so the
    // origin is a consequence of the arrangement rather than of which monitor
    // happened to be dragged.
    function normaliseArrangement(): void {
        let minX = Infinity;
        let minY = Infinity;

        for (const mon of root.source.monitors) {
            const at = root.arrangedPosition(mon);
            minX = Math.min(minX, at.x);
            minY = Math.min(minY, at.y);
        }

        if (!isFinite(minX) || !isFinite(minY) || (minX === 0 && minY === 0))
            return;

        const next = ({});
        for (const mon of root.source.monitors) {
            const at = root.arrangedPosition(mon);
            next[mon.name] = { x: at.x - minX, y: at.y - minY };
        }

        root.arrangeDraft = next;
    }

    // Only the ones that actually moved. Normalising can shift every monitor
    // at once, and it can equally shift them all back to where they already
    // were -- the compositor is told about the difference, not about the
    // operation.
    //
    // Built on specOf and NOT on draftOf: an unapplied mode sitting in the
    // other draft belongs to the button that was not pressed, and smuggling it
    // out with a position would apply a mode change nobody confirmed.
    function arrangementSpecs(): var {
        const specs = [];

        for (const mon of root.source.monitors) {
            const at = root.arrangedPosition(mon);
            if (at.x === (mon.x ?? 0) && at.y === (mon.y ?? 0))
                continue;

            specs.push({
                spec: Object.assign({}, Monitors.specOf(mon), { position: `${at.x}x${at.y}` }),
                revert: Monitors.specOf(mon)
            });
        }

        return specs;
    }

    // ONE CALL FOR THE WHOLE ARRANGEMENT, and this is not tidiness. Moving two
    // monitors in two commands means a moment where the first has moved and the
    // second has not, which for a layout that ends up correct is a flash of one
    // that overlaps -- and every window on the desktop is re-laid out for both
    // of them. So `apply` takes any number of specs, five arguments each, and
    // the script decides how atomic it can make them: Hyprland gets one eval
    // holding several hl.monitor calls, niri gets them back to back over its
    // socket, which is as close as it has.
    //
    // Named for what it does rather than for how it used to do it -- there is no
    // eval in this file any more.
    function applyArrangement_(specs: var): void {
        let args = ["desktop-monitors", "apply"];
        for (const spec of specs)
            args = args.concat(Monitors.specArgs(spec));

        arranger.command = args;
        arranger.running = true;
    }

    function applyArrangement(): void {
        const specs = root.arrangementSpecs();
        if (specs.length === 0)
            return;

        root.arrangePending = specs;
        root.arrangeSeconds = root.revertAfter;
        root.applyArrangement_(specs.map(entry => entry.spec));
    }

    function keepArrangement(): void {
        if (!root.arrangePending)
            return;

        // Written one at a time, waiting for each. `desktop-monitors set` reads
        // the whole state file, edits one record and writes it back, so two
        // copies started together would each save what they read before the
        // other wrote -- and the second monitor's position would land in a
        // file that had already forgotten the first's.
        root.persistQueue = root.arrangePending.map(entry => entry.spec);
        root.arrangePending = null;
        root.arrangeDraft = ({});
        root.pumpPersist();
    }

    function revertArrangement(): void {
        if (!root.arrangePending)
            return;

        const back = root.arrangePending.map(entry => entry.revert);
        root.arrangePending = null;
        root.arrangeDraft = ({});
        root.applyArrangement_(back);
    }

    property var persistQueue: []

    function pumpPersist(): void {
        if (persister.running)
            return;

        if (root.persistQueue.length === 0) {
            root.source.settleOverrides();
            return;
        }

        const head = root.persistQueue[0];
        root.persistQueue = root.persistQueue.slice(1);

        persister.command = ["desktop-monitors", "set"].concat(Monitors.specArgs(head));
        persister.running = true;
    }

    Process {
        id: arranger

        onExited: root.source.reload()
    }

    // A Process and not execDetached, unlike the mode path's persist: this one
    // has a queue behind it and the next write cannot start until this one has
    // finished. See keepArrangement.
    Process {
        id: persister

        onExited: root.pumpPersist()
    }

    // Bound to the pending state and not to the page being on screen, for the reason the
    // other countdown gives: the whole point of a revert is that it fires
    // whether or not anybody is still looking at this page.
    Timer {
        id: arrangeCountdown

        interval: 1000
        repeat: true
        running: root.arrangePending !== null

        onTriggered: {
            root.arrangeSeconds--;
            if (root.arrangeSeconds <= 0)
                root.revertArrangement();
        }
    }

    Note {
        text: "Drag a screen to say where it sits. Edges snap to the "
            + "neighbours they are near, and nothing reaches the "
            + "compositor until Apply."
    }

    MonitorMap {
        // Off while a MODE change is waiting to be confirmed, and while an
        // arrangement is. Two provisional changes to the same monitors, each
        // with its own countdown, is a state with no honest way back -- the
        // same rule the cards apply to each other.
        enabled: !root.modePending && root.arrangePending === null

        // BY NAME, so that a screen keeps its place in the list wherever it is
        // moved to: a ScriptModel over it would otherwise hold on to the old
        // coordinates of one that changed place.
        screens: root.source.monitors.slice().sort((a, b) => a.name < b.name ? -1 : 1).map(mon => {
            const at = root.arrangedPosition(mon);
            const size = root.logicalSize(mon);
            return {
                name: mon.name ?? "",
                x: at.x,
                y: at.y,
                width: size.w,
                height: size.h,
                focused: mon.focused ?? false,
                // Since the last apply, so it is part of what Apply would send.
                moved: at.x !== (mon.x ?? 0) || at.y !== (mon.y ?? 0)
            };
        })

        onMoveRequested: (name, x, y, snap) => {
            const mon = root.source.monitors.find(entry => entry.name === name);
            if (!mon)
                return;
            const snapped = root.snapPosition(mon, x, y, snap);
            root.setArranged(name, snapped.x, snapped.y);
        }

        onDropped: root.normaliseArrangement()
    }

    Note {
        visible: root.arrangeOverlaps
        tone: "warning"
        text: "Two screens are on top of each other. Neither compositor "
            + "refuses it, but the overlapping strip is drawn by both and "
            + "the pointer behaves as though one of them is not there."
    }

    // Same grammar as the monitor cards: Apply while there is a difference, then
    // a question with a countdown on it.
    ButtonsRow {
        visible: root.arrangeDirty && root.arrangePending === null

        buttons: [
            { id: "reset", text: "Reset" },
            { id: "apply", text: "Apply", filled: true, enabled: !root.modePending }
        ]

        onPressed: id => {
            if (id === "reset")
                root.arrangeDraft = ({});
            else if (id === "apply")
                root.applyArrangement();
        }
    }

    PendingRow {
        visible: root.arrangePending !== null

        question: "Keep this arrangement?"
        seconds: root.arrangeSeconds

        onKept: root.keepArrangement()
        onReverted: root.revertArrangement()
    }
}
