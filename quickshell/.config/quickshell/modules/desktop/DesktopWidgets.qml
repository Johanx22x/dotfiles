pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.modules

// Which widgets are on the desktop of each monitor, and where. A theme draws
// them; the grid, what fits in it and what is remembered are here, so that two
// themes put the same clock in the same place.
//
// POSITIONS ARE CELLS AND NOT PIXELS, counted from the top left corner. A cell
// that does not exist on a smaller monitor does not lose the widget: it is shown
// in the nearest free one and goes back when the room does.
Singleton {
    id: root

    readonly property var sizes: ({ S: [1, 1], M: [2, 1], L: [2, 2] })

    readonly property var kinds: [
        { kind: "clock",     title: "Clock",     sizes: ["S", "M"], glyph: Icons.clock },
        { kind: "calendar",  title: "Calendar",  sizes: ["S", "L"], glyph: Icons.calendar },
        { kind: "music",     title: "Music",     sizes: ["S", "M"], glyph: Icons.music },
        { kind: "system",    title: "System",    sizes: ["S", "M"], glyph: Icons.cpu },
        { kind: "batteries", title: "Batteries", sizes: ["S", "M"], glyph: Icons.battery },
        { kind: "timer",     title: "Timer",     sizes: ["S"],      glyph: Icons.timerSand },
        { kind: "shelf",     title: "Shelf",     sizes: ["M"],      glyph: Icons.folderImage },
        { kind: "capture",   title: "Capture",   sizes: ["M"],      glyph: Icons.record },
        { kind: "updates",   title: "Updates",   sizes: ["S"],      glyph: Icons.update },
        { kind: "github",    title: "GitHub",    sizes: ["M", "L", "S"], glyph: Icons.terminal },
        { kind: "replays",   title: "Replays",   sizes: ["M", "L"], glyph: Icons.replay },
        { kind: "screenshots", title: "Screenshots", sizes: ["L", "M"], glyph: Icons.camera },
        { kind: "playing",   title: "Continue playing", sizes: ["L", "M"], glyph: Icons.gamepad }
    ]

    function describe(kind: string): var {
        return root.kinds.find(known => known.kind === kind) ?? null;
    }

    // ---------------- Editing -----------------------------------------------

    property bool editing: false

    function edit(): void {
        Surfaces.dismiss();
        root.editing = Themes.draws("desktop");
    }

    function done(): void {
        root.editing = false;
    }

    Connections {
        target: Themes

        function onNameChanged(): void {
            root.editing = false;
        }
    }

    // ---------------- What is on a monitor ----------------------------------

    // A monitor nobody arranged starts with these.
    readonly property var starting: [
        { kind: "clock",     size: "S", column: 0, row: 0 },
        { kind: "calendar",  size: "S", column: 1, row: 0 },
        { kind: "music",     size: "M", column: 0, row: 1 },
        { kind: "system",    size: "M", column: 0, row: 2 },
        { kind: "batteries", size: "M", column: 0, row: 3 }
    ]

    function layoutOf(key: string): var {
        const stored = Config.widgetsByMonitor?.[key];
        // By its length and not Array.isArray, which says no to a list read back
        // from the config file: every restart would have lost the layout.
        if (stored?.length === undefined)
            return root.starting;
        return Array.from(stored).filter(widget => widget && root.describe(widget.kind)?.sizes.includes(widget.size)
            && widget.column >= 0 && widget.row >= 0);
    }

    function store(key: string, layout: var): void {
        if (!key)
            return;
        const next = Object.assign({}, Config.widgetsByMonitor);
        next[key] = layout;
        Config.widgetsByMonitor = next;
    }

    // ---------------- The grid ----------------------------------------------

    function fits(placed: var, size: string, column: int, row: int, columns: int, rows: int): bool {
        const [w, h] = root.sizes[size];
        if (column < 0 || row < 0 || column + w > columns || row + h > rows)
            return false;
        return !placed.some(other => {
            if (!other)
                return false;
            const [ow, oh] = root.sizes[other.size];
            return column < other.column + ow && other.column < column + w
                && row < other.row + oh && other.row < row + h;
        });
    }

    function nearest(placed: var, size: string, column: int, row: int, columns: int, rows: int): var {
        let best = null;
        let distance = Infinity;
        for (let c = 0; c < columns; c++)
            for (let r = 0; r < rows; r++) {
                const d = Math.hypot(c - column, r - row);
                if (d < distance && root.fits(placed, size, c, r, columns, rows)) {
                    best = { column: c, row: r };
                    distance = d;
                }
            }
        return best;
    }

    // Where each widget of a layout is drawn on a grid of this size, in the
    // layout's own order. The ones that fit go first, so a widget that lost its
    // cell never takes one from a widget that still has its own. Null is a
    // widget with no room at all.
    function place(layout: var, columns: int, rows: int): var {
        const out = layout.map(() => null);
        layout.forEach((widget, i) => {
            if (root.fits(out, widget.size, widget.column, widget.row, columns, rows))
                out[i] = { size: widget.size, column: widget.column, row: widget.row };
        });
        layout.forEach((widget, i) => {
            if (out[i])
                return;
            const spot = root.nearest(out, widget.size, widget.column, widget.row, columns, rows);
            if (spot)
                out[i] = { size: widget.size, column: spot.column, row: spot.row };
        });
        return out;
    }

    // ---------------- Changes, each on one monitor --------------------------

    function add(key: string, kind: string, columns: int, rows: int): bool {
        const layout = root.layoutOf(key);
        const size = root.describe(kind)?.sizes[0];
        const spot = size ? root.nearest(root.place(layout, columns, rows), size, 0, 0, columns, rows) : null;
        if (!spot)
            return false;
        root.store(key, [...layout, { kind: kind, size: size, column: spot.column, row: spot.row }]);
        return true;
    }

    function remove(key: string, index: int): void {
        root.store(key, root.layoutOf(key).filter((_, i) => i !== index));
    }

    function others(key: string, index: int, columns: int, rows: int): var {
        return root.place(root.layoutOf(key), columns, rows).map((spot, i) => i === index ? null : spot);
    }

    function move(key: string, index: int, column: int, row: int, columns: int, rows: int): bool {
        const layout = root.layoutOf(key);
        const widget = layout[index];
        if (!widget || !root.fits(root.others(key, index, columns, rows), widget.size, column, row, columns, rows))
            return false;
        root.store(key, layout.map((other, i) => i === index
            ? { kind: other.kind, size: other.size, column: column, row: row } : other));
        return true;
    }

    // To the next size the widget has, or to the one named.
    function resize(key: string, index: int, columns: int, rows: int, wanted: string): bool {
        const layout = root.layoutOf(key);
        const widget = layout[index];
        const choices = root.describe(widget?.kind ?? "")?.sizes ?? [];
        const size = wanted ? (choices.includes(wanted) ? wanted : "")
            : choices[(choices.indexOf(widget?.size) + 1) % choices.length];
        if (!size || size === widget.size)
            return false;
        const spot = root.nearest(root.others(key, index, columns, rows), size,
            widget.column, widget.row, columns, rows);
        if (!spot)
            return false;
        root.store(key, layout.map((other, i) => i === index
            ? { kind: other.kind, size: size, column: spot.column, row: spot.row } : other));
        return true;
    }

    IpcHandler {
        target: "widgets"

        function edit(): void {
            root.edit();
        }

        function done(): void {
            root.done();
        }
    }
}
