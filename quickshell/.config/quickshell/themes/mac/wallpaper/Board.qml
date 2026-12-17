pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.themes.mac

// The layouts that show many wallpapers at once: a grid, the same grid tilted
// into a floor, and a honeycomb. The strip of slices is WallpaperCarousel's own.
//
// THE LIST IS READ ROW BY ROW, `columns` to a row, and that is the whole of the
// navigation: left and right are one step, up and down are one row. In the
// honeycomb a row zigzags, because every other column sits half a cell lower,
// which keeps the six neighbours of a hexagon one or two keys away.
//
// ONLY THE ROWS ON SCREEN ARE MADE. A fixed set of tiles is laid over the rows
// around `shownRow`, and EACH TILE KEEPS ITS ROW while the board moves: when a
// row scrolls out at one end, its tiles take the row coming in at the other,
// the way the strip's thirteen slices do. Handing every tile the next row at
// once, as this did at first, made the whole board reload its pictures on each
// step, and it went black for a moment.
Item {
    id: root

    // "grid", "isometric" or "honeycomb".
    property string layout: "grid"
    property var list: []
    property int chosen: -1
    property real unit: 1
    property real density: 1
    // The band the rows are centred in, between the tabs and the caption.
    property real areaTop: 0
    property real areaBottom: height
    // Given an entry, its download's share done or -1, and its mark.
    property var progressOf: entry => -1
    property var markerOf: entry => ""
    signal picked(int index)

    readonly property int count: root.list.length
    readonly property bool hex: root.layout === "honeycomb"
    readonly property bool tilted: root.layout === "isometric"

    // ---- the cell ----

    readonly property real cellWidth: root.unit * (root.hex ? 12.9 : root.tilted ? 8.6 : 13.5)
    readonly property real cellHeight: root.hex ? root.cellWidth * 0.866 : root.cellWidth * 9 / 16
    readonly property real gap: root.unit * (root.tilted ? 0.75 : 1.3)
    // THE HONEYCOMB IS LOOSE, NOT TIGHT. Its cells do not interlock edge to
    // edge: a column is 0.88 of a cell from the next and a cell is 1.12 of its
    // height from the one below, so a thin, even seam of the wallpaper behind
    // runs round every one. That is the look it was asked to have.
    readonly property real columnStep: root.hex ? 0.88 * root.cellWidth : root.cellWidth + root.gap
    readonly property real rowStep: root.hex ? 1.12 * root.cellHeight : root.cellHeight + root.gap

    // As many columns as fit whole. The honeycomb has as many as it takes to
    // run off both sides of the screen, and slides sideways to show a chosen
    // one at an edge. The tilted floor is laid out at half size and scaled up
    // once turned (see `plane`), so it fits a fixed seven.
    readonly property int columns: root.tilted ? 7
        : root.hex ? Math.ceil(root.width / root.columnStep) + 1
        : Math.max(2, Math.floor((root.width - 8 * root.unit + root.gap) / root.columnStep))
    readonly property int rows: Math.max(1, Math.ceil(root.count / root.columns))

    readonly property int chosenRow: root.chosen >= 0 ? Math.floor(root.chosen / root.columns) : 0
    readonly property int chosenColumn: root.chosen >= 0 ? root.chosen % root.columns : 0

    // The band the rows are laid in. The honeycomb runs under the tabs and the
    // caption, edge to edge, as cells do in a comb; the grid keeps between them.
    readonly property real bandTop: root.hex ? 0 : root.areaTop
    readonly property real bandBottom: root.hex ? root.height : root.areaBottom
    readonly property int fitRows: Math.max(1, Math.floor((root.bandBottom - root.bandTop + root.gap) / root.rowStep))

    // The row in the middle of the band. The band always holds whole rows: the
    // chosen one as near its middle as they allow, and never empty space past
    // the first or the last row, where the board stops and the choice moves
    // over it instead. The floor has no edge to show, so it always follows.
    readonly property real targetRow: {
        if (root.tilted)
            return root.chosenRow;
        if (root.rows <= root.fitRows)
            return (root.rows - 1) / 2;
        const first = Math.max(0, Math.min(root.rows - root.fitRows,
            root.chosenRow - Math.floor((root.fitRows - 1) / 2)));
        return first + (root.fitRows - 1) / 2;
    }
    property real shownRow: root.targetRow
    // The floor scrolls sideways to keep the chosen tile in the middle; the
    // honeycomb only as far as it takes to have the chosen cell whole on screen.
    readonly property real targetColumn: {
        const middle = (root.columns - 1) / 2;
        if (root.tilted)
            return root.chosenColumn;
        if (!root.hex)
            return middle;
        const room = (root.width / 2 - root.cellWidth / 2 - 1.5 * root.unit) / root.columnStep;
        return Math.max(root.chosenColumn - room, Math.min(root.chosenColumn + room, middle));
    }
    property real shownColumn: root.targetColumn

    Behavior on shownRow {
        NumberAnimation { duration: 450; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut }
    }

    Behavior on shownColumn {
        NumberAnimation { duration: 450; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut }
    }

    // Rows above and below the one in the middle that get tiles. Enough that
    // the row a tile is handed when it wraps round is out of sight: off the
    // screen for the flat layouts, and on the floor past where its fade ends
    // (`opacity` below), or it would be seen loading, dark, at the far edge.
    readonly property int reach: root.tilted ? 6 : Math.ceil(root.height / root.rowStep / 2) + 1

    // Where a cell's top left corner goes, in the coordinates of `plane`.
    function cellX(column: int): real {
        return plane.width / 2 - root.cellWidth / 2 + (column - root.shownColumn) * root.columnStep;
    }

    function cellY(row: real, column: int): real {
        const middle = root.tilted ? plane.height / 2 : (root.bandTop + root.bandBottom) / 2;
        const stagger = root.hex && column % 2 === 1 ? root.rowStep / 2 : 0;
        return middle + (row - root.shownRow) * root.rowStep - root.cellHeight / 2 + stagger;
    }

    // THE FLOOR. Turned about the vertical axis and then tipped back, which is
    // the isometric look; QtQuick's Rotation projects with the eye 1024 px from
    // the plane, so the floor is laid out at half size, where that perspective
    // is gentle, and scaled up after turning. Untilted, the plane is the screen.
    Item {
        id: plane

        readonly property real half: root.tilted ? 0.5 : 1

        width: root.width * plane.half
        height: root.height * plane.half
        x: (root.width - width) / 2
        y: (root.height - height) / 2

        transform: root.tilted ? [turn, tip, grow] : []

        Rotation {
            id: turn

            origin.x: plane.width / 2
            origin.y: plane.height / 2
            axis { x: 0; y: 0; z: 1 }
            angle: -34
        }

        Rotation {
            id: tip

            origin.x: plane.width / 2
            origin.y: plane.height / 2
            axis { x: 1; y: 0; z: 0 }
            angle: 50
        }

        Scale {
            id: grow

            origin.x: plane.width / 2
            origin.y: plane.height / 2
            xScale: 1 / plane.half * 0.9
            yScale: 1 / plane.half * 0.9
        }

        // Under the chosen tile of the floor, so it looks lifted off it.
        Rectangle {
            visible: root.tilted && root.chosen >= 0
            x: root.cellX(root.chosenColumn) + root.unit * 0.5
            y: root.cellY(root.chosenRow, root.chosenColumn) + root.unit * 0.5
            width: root.cellWidth
            height: root.cellHeight
            radius: root.unit * 0.5
            color: Qt.rgba(0, 0, 0, 0.45)
        }

        Repeater {
            // None while hidden, so a strip on screen does not load the
            // pictures of a board nobody sees.
            model: root.visible ? (2 * root.reach + 1) * root.columns : 0

            Item {
                id: slot

                required property int index

                readonly property int column: slot.index % root.columns
                readonly property int band: Math.floor(slot.index / root.columns)
                // The rows on screen run from `first`; this tile has the one of
                // them that is its band, counted round, so it only changes when
                // that row leaves the screen.
                readonly property int span: 2 * root.reach + 1
                readonly property int first: Math.round(root.shownRow) - root.reach
                readonly property int row: slot.first + ((slot.band - slot.first) % slot.span + slot.span) % slot.span
                readonly property int cell: slot.row * root.columns + slot.column
                readonly property var entry: slot.row >= 0 && slot.cell < root.count ? root.list[slot.cell] : null
                readonly property bool chosen: slot.cell === root.chosen
                readonly property real away: Math.hypot(slot.column - root.chosenColumn, slot.row - root.chosenRow)
                // How much of the tile is past the band, as a share of it.
                // Those rows fade, except in the honeycomb, which runs off the
                // edges of the screen on purpose.
                readonly property real outside: root.hex || root.tilted ? 0
                    : Math.max(0, root.bandTop - slot.y, slot.y + slot.height - root.bandBottom) / slot.height

                visible: slot.entry !== null && slot.opacity > 0
                x: root.cellX(slot.column)
                y: root.cellY(slot.row, slot.column)
                width: root.cellWidth
                height: root.cellHeight
                z: slot.chosen ? 10 : 1
                opacity: root.tilted ? Math.max(0, Math.min(1, 1.5 - 0.27 * slot.away))
                    : Math.max(0, 1 - 3 * slot.outside)

                // The accent around the chosen one: a ring for a card, a larger
                // hexagon behind it for a cell.
                Rectangle {
                    visible: slot.chosen && !root.hex
                    anchors.fill: tile
                    anchors.margins: -3
                    radius: tile.radius + 3
                    color: "transparent"
                    border.width: 3
                    border.color: Theme.primary
                }

                HexShape {
                    visible: slot.chosen && root.hex
                    anchors.fill: tile
                    anchors.margins: -root.unit * 0.22
                    color: Theme.primary
                }

                Tile {
                    id: tile

                    // The chosen one grows, and on the floor rises towards the
                    // eye, which on a tipped plane is up and to the left.
                    readonly property real grow: slot.chosen ? (root.hex ? 1.06 : 1.1) : 1

                    width: slot.width * tile.grow
                    height: slot.height * tile.grow
                    x: (slot.width - width) / 2 - (slot.chosen && root.tilted ? root.unit * 0.5 : 0)
                    y: (slot.height - height) / 2 - (slot.chosen && root.tilted ? root.unit * 0.5 : 0)
                    entry: slot.entry
                    chosen: slot.chosen
                    density: root.density * (root.tilted ? 2 : 1)
                    // At the size it has when chosen, so growing into it
                    // decodes nothing again.
                    textureSize: Qt.size(Math.ceil(slot.width * 1.1 * tile.density), Math.ceil(slot.height * 1.1 * tile.density))
                    shape: root.hex ? "hex" : "rect"
                    radius: root.unit * (root.tilted ? 0.5 : 0.8)
                    dim: slot.away
                    // Every cell of the comb at full strength, as in the
                    // picture it was drawn from; the accent says which one.
                    shaded: !root.hex
                    progress: slot.entry ? root.progressOf(slot.entry) : -1
                    marker: slot.entry ? root.markerOf(slot.entry) : ""
                    onPicked: root.picked(slot.cell)

                    Behavior on width { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
                }
            }
        }
    }
}
