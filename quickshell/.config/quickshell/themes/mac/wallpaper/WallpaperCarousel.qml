pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Wayland
import QtQuick
import qs
import qs.modules.wallpaper
import qs.themes.mac
import "../components"

// Slanted slices of the wallpapers, the chosen one wide in the middle, over a
// blurred copy of it.
//
// TWO TABS, ONE CAROUSEL. Collection is the folder; Workshop is a search of
// Wallpaper Engine's videos on Steam, drawn in the same slices. Tab switches.
// Enter on a Workshop result downloads it and puts it on, and the carousel
// comes back to the collection with the new one in the middle. What is found
// and downloaded is WorkshopState's; this file only draws it.
//
// FOUR LAYOUTS, chosen under the gear at the top right or in the settings:
// the strip of slices, drawn here, and a grid, a tilted grid and a honeycomb,
// drawn by Board.qml. The gear also holds the rotation of the wallpaper, which
// is WallpaperRotation's. The strip is a ring when it shows the collection; the
// others are read row by row and stop at their ends.
PanelWindow {
    id: root

    required property var modelData
    readonly property int screenWidth: root.modelData?.width ?? 0
    readonly property int screenHeight: root.modelData?.height ?? 0

    // The unit of the drawing: a hundredth of the width, more when upright.
    readonly property real unit: root.screenWidth / 100 * (root.screenWidth < root.screenHeight ? 1.55 : 1)
    readonly property real stripHeight: 27 * root.unit
    readonly property real stripTop: root.screenHeight / 2 - root.stripHeight / 2 - 1.5 * root.unit

    property string mode: "collection"
    readonly property bool workshop: root.mode === "workshop"
    readonly property var list: root.workshop ? WorkshopState.entries : WallpaperLibrary.entries
    readonly property int count: root.list.length

    property bool filtersOpen: false
    property bool settingsOpen: false

    // WHICH MONITOR ENTER PUTS IT ON: a connector name, or "" for all of them.
    // Opens on all of them while they show the same, and on this one when they
    // differ, since that is the one being looked at.
    property string target: ""
    readonly property var screens: Screens.all
    readonly property bool manyScreens: root.screens.length > 1
    // What the target monitor shows now: where the carousel opens.
    readonly property string targetPath: root.target === ""
        ? WallpaperLibrary.currentPath : WallpaperLibrary.pathFor(root.target)
    readonly property int targetIndex: WallpaperLibrary.entries.findIndex(entry => entry.path === root.targetPath)
    onTargetChanged: if (root.visible && !root.workshop && root.targetIndex >= 0)
        root.jump(root.targetIndex)

    function nextTarget(): void {
        const names = ["", ...root.screens.map(screen => screen.name)];
        root.target = names[(names.indexOf(root.target) + 1) % names.length];
    }

    // The layout is the theme's `carousel` option. "slices" is the strip.
    readonly property string layout: Mac.carouselLayout
    readonly property bool gridded: root.layout !== "slices"
    // Up and down move a row on a board, and one step on the strip.
    readonly property int rowStep: root.gridded ? board.columns : 1
    // The strip's place may be past the end of the ring; a board's may not.
    onLayoutChanged: root.jump(root.count > 0 ? (root.place % root.count + root.count) % root.count : 0)
    property string toast: ""
    // A download that finished: the path to show once the library has it.
    property string pendingPath: ""
    property int collectionPlace: 0
    property int workshopPlace: 0
    property string firstResult: ""

    // Where the choice is, counted without ever wrapping: the collection is a
    // ring, and going past its end is one step and not a trip back. "shown"
    // runs after it, and every slice is placed from there. The Workshop's
    // results are a line that grows as more pages come, so it stops at its ends.
    property int place: 0
    property real shown: 0
    readonly property int chosen: root.indexAt(root.place)
    readonly property var current: root.list[root.chosen] ?? null

    // Two to a side never repeat one: a short list shows each of its own once.
    readonly property int reachRight: Math.min(5, Math.floor(root.count / 2))
    readonly property int reachLeft: Math.min(5, Math.floor((root.count - 1) / 2))

    readonly property var downloadOf: root.current ? (WorkshopState.progress[root.current.id ?? ""] ?? null) : null

    function indexAt(place: int): int {
        if (root.count === 0)
            return -1;
        if (root.workshop || root.gridded)
            return place >= 0 && place < root.count ? place : -1;
        return (place % root.count + root.count) % root.count;
    }

    function go(place: int): void {
        if (root.count === 0)
            return;
        if (root.workshop || root.gridded)
            place = Math.max(0, Math.min(root.count - 1, place));
        // Another page of results before the last row is reached.
        if (root.workshop && place >= root.count - Math.max(4, 2 * root.rowStep))
            WorkshopState.more();
        root.place = place;
        glide.to = place;
        glide.restart();
    }

    function jump(index: int): void {
        glide.stop();
        root.place = Math.max(0, index);
        root.shown = root.place;
    }

    function switchTo(mode: string): void {
        if (mode === root.mode)
            return;
        if (root.workshop)
            root.workshopPlace = root.place;
        else
            root.collectionPlace = root.place;
        root.filtersOpen = false;
        root.mode = mode;
        if (root.workshop) {
            if (!WorkshopState.started)
                WorkshopState.refresh();
            root.jump(Math.min(root.workshopPlace, Math.max(0, root.count - 1)));
            search.forceActiveFocus();
        } else {
            root.jump(root.collectionPlace);
            ground.forceActiveFocus();
        }
    }

    // Enter. A Workshop result already downloaded is simply put on.
    function apply(download: bool): void {
        const entry = root.current;
        if (!entry)
            return;
        if (!root.workshop || (entry.downloaded && entry.path !== "")) {
            WallpaperState.apply(entry.path, root.target);
            return;
        }
        WorkshopState.download(entry.id, !download, root.target);
    }

    // Escape, from the innermost thing outwards.
    function back(): void {
        if (root.settingsOpen)
            root.settingsOpen = false;
        else if (root.filtersOpen)
            root.filtersOpen = false;
        else if (WorkshopState.needsLogin)
            WorkshopState.needsLogin = false;
        else if (root.workshop && root.downloadOf && WorkshopState.downloading === root.current?.id)
            WorkshopState.cancel();
        else if (root.workshop && search.text !== "")
            search.text = "";
        else
            WallpaperState.close();
    }

    // Ctrl + comma, from wherever the keyboard is: the gear at the top right.
    function shortcut(event: var): void {
        if (event.key === Qt.Key_Comma && (event.modifiers & Qt.ControlModifier)) {
            root.settingsOpen = !root.settingsOpen;
            event.accepted = true;
        } else if (event.key === Qt.Key_S && (event.modifiers & Qt.ControlModifier) && root.manyScreens) {
            root.nextTarget();
            event.accepted = true;
        }
    }

    readonly property string arrows: root.gridded ? "← → ↑ ↓" : "← →"

    function size(bytes: real): string {
        return bytes >= 1024 * 1048576 ? `${(bytes / 1073741824).toFixed(1)} GiB`
            : `${Math.max(1, Math.round(bytes / 1048576))} MiB`;
    }

    function stars(rating: int): string {
        return rating > 0 ? "★".repeat(rating) + "☆".repeat(5 - rating) : "";
    }

    // The line under the title of the one in the middle.
    readonly property string detail: {
        const entry = root.current;
        if (!entry)
            return "";
        if (!root.workshop)
            return `${root.chosen + 1} of ${root.count}${entry.workshop ? " · from the Workshop" : ""}`;
        const progress = root.downloadOf;
        if (progress)
            return progress.size > 0
                ? `Downloading ${root.size(progress.received)} of ${root.size(progress.size)}`
                : "Starting the download…";
        if (WorkshopState.queued.some(q => q.id === entry.id))
            return "Waiting for the download before it";
        const refused = WorkshopState.refused[entry.id];
        if (refused)
            return refused;
        if (entry.downloaded)
            return "In your collection · Enter puts it on";
        return [root.size(entry.size), root.stars(entry.rating), `${root.chosen + 1} of ${root.count}`]
            .filter(part => part !== "").join(" · ");
    }

    // What the results are. The Workshop's own total is only a count of matches
    // when something was typed; with nothing typed it counts the whole Workshop.
    readonly property string browsing: {
        if (WorkshopState.query.trim() !== "")
            return WorkshopState.total > 0
                ? `${WorkshopState.total.toLocaleString(Qt.locale("en_US"), "f", 0)} found` : "";
        const sort = WorkshopState.sorts.find(s => s.value === WorkshopState.sort)?.label ?? "";
        if (WorkshopState.sort !== "trend")
            return sort;
        const window = WorkshopState.windows.find(w => w.value === WorkshopState.days)?.label.toLowerCase() ?? "";
        return WorkshopState.days === 1 ? "Trending today" : `Trending this ${window}`;
    }

    readonly property string emptyText: {
        if (!root.workshop)
            return `No wallpapers in ${WallpaperLibrary.folderLabel}`;
        if (WorkshopState.error !== "")
            return WorkshopState.error;
        return WorkshopState.searching ? "Searching the Workshop…" : "Nothing on the Workshop matches";
    }

    NumberAnimation {
        id: glide

        target: root
        property: "shown"
        duration: 500
        easing.type: Easing.Bezier
        easing.bezierCurve: Mac.easeOut
    }

    Timer {
        id: toastTimer

        interval: 3500
        onTriggered: root.toast = ""
    }

    screen: modelData
    visible: WallpaperState.isOpen
    WlrLayershell.namespace: "quickshell-wallpaper"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    anchors {
        top: true
        left: true
    }
    implicitWidth: root.screenWidth
    implicitHeight: root.screenHeight

    onVisibleChanged: {
        if (!root.visible) {
            root.filtersOpen = false;
            root.settingsOpen = false;
            return;
        }
        root.mode = "collection";
        root.target = WallpaperLibrary.split ? (root.modelData?.name ?? "") : "";
        root.jump(root.targetIndex >= 0 ? root.targetIndex : WallpaperLibrary.currentIndex);
        // The rotation can have moved since the last look: from a terminal,
        // from the settings, or by the timer itself. Two short processes.
        WallpaperRotation.probe();
        ground.forceActiveFocus();
        appear.restart();
    }

    // Takes a Workshop wallpaper out of the collection again. The strip stays
    // where it was, on the one that slides into its place, and does not run
    // back to the wallpaper that is on.
    function forget(): void {
        if (root.workshop || !root.current?.workshop)
            return;
        const list = WallpaperLibrary.entries;
        const next = list[root.chosen + 1] ?? list[root.chosen - 1];
        root.pendingPath = next?.path ?? "";
        WorkshopState.remove(root.current.path);
    }

    // The folder changed under the open picker.
    Connections {
        target: WallpaperLibrary

        // The timer moves with every change of wallpaper.
        function onCurrentPathChanged(): void {
            if (root.settingsOpen)
                WallpaperRotation.probe();
        }

        function onEntriesChanged(): void {
            if (!WallpaperState.isOpen || root.workshop)
                return;
            const fresh = root.pendingPath !== ""
                ? WallpaperLibrary.entries.findIndex(entry => entry.path === root.pendingPath) : -1;
            if (fresh >= 0)
                root.pendingPath = "";
            root.jump(fresh >= 0 ? fresh : root.targetIndex >= 0 ? root.targetIndex : WallpaperLibrary.currentIndex);
        }
    }

    Connections {
        target: WorkshopState

        // A new search starts at its first result; another page, or a result
        // marked downloaded, leaves the choice where it is.
        function onEntriesChanged(): void {
            const first = WorkshopState.entries[0]?.id ?? "";
            if (first === root.firstResult)
                return;
            root.firstResult = first;
            root.workshopPlace = 0;
            if (root.workshop)
                root.jump(0);
        }

        function onAdded(path: string, applied: bool): void {
            if (!WallpaperState.isOpen)
                return;
            root.toast = applied ? "Added to your collection and put on" : "Added to your collection";
            toastTimer.restart();
            root.pendingPath = path;
            root.collectionPlace = Math.max(0, WallpaperLibrary.entries.findIndex(entry => entry.path === path));
            root.switchTo("collection");
        }
    }

    ParallelAnimation {
        id: appear

        NumberAnimation { target: ground; property: "opacity"; from: 0; to: 1; duration: 250 }
        NumberAnimation {
            target: strip
            property: "rise"
            from: 24
            to: 0
            duration: 500
            easing.type: Easing.Bezier
            easing.bezierCurve: Mac.easeOut
        }
    }

    // One choice in the filters: a pill that is on or off.
    component Chip: Rectangle {
        id: chip

        property string text: ""
        property bool selected: false
        signal picked

        implicitWidth: chipLabel.implicitWidth + 24
        implicitHeight: chipLabel.implicitHeight + 12
        radius: height / 2
        color: chip.selected ? Mac.film3 : chipPointer.containsMouse ? Mac.film : "transparent"
        border.width: 1
        border.color: Mac.edge

        Label {
            id: chipLabel

            anchors.centerIn: parent
            text: chip.text
            size: 12.5
            font.weight: chip.selected ? Font.DemiBold : Font.Medium
        }

        MouseArea {
            id: chipPointer

            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: chip.picked()
        }
    }

    MouseArea {
        id: ground

        property double stepped: 0

        width: root.screenWidth
        height: root.screenHeight
        acceptedButtons: Qt.AllButtons
        focus: true
        onClicked: {
            if (root.settingsOpen)
                root.settingsOpen = false;
            else if (root.filtersOpen)
                root.filtersOpen = false;
            else
                WallpaperState.close();
        }

        Keys.onEscapePressed: root.back()
        Keys.onLeftPressed: root.go(root.place - 1)
        Keys.onUpPressed: root.go(root.place - root.rowStep)
        Keys.onRightPressed: root.go(root.place + 1)
        Keys.onDownPressed: root.go(root.place + root.rowStep)
        Keys.onPressed: event => root.shortcut(event)
        Keys.onReturnPressed: root.apply(false)
        Keys.onEnterPressed: root.apply(false)
        Keys.onTabPressed: root.switchTo("workshop")
        Keys.onBacktabPressed: root.switchTo("workshop")
        Keys.onDeletePressed: root.forget()

        // A touchpad sends dozens of these for one push.
        WheelHandler {
            acceptedDevices: PointerDevice.AllDevices
            orientation: Qt.Vertical | Qt.Horizontal
            onWheel: event => {
                const turn = event.angleDelta.y || event.angleDelta.x
                    || event.pixelDelta.y || event.pixelDelta.x;
                const now = Date.now();
                if (turn === 0 || now - ground.stepped < 110)
                    return;
                ground.stepped = now;
                root.go(root.place + (turn < 0 ? 1 : -1) * root.rowStep);
            }
        }

        Backdrop {
            anchors.fill: parent
            entry: root.visible ? root.current : null
            sharp: root.layout === "honeycomb"
        }

        Item {
            id: strip

            property real rise: 0

            visible: !root.gridded
            width: parent.width
            height: root.stripHeight
            y: root.stripTop + strip.rise
            // Old results stay while new ones are on their way, but dimmed.
            opacity: root.workshop && WorkshopState.searching ? 0.45 : 1

            Behavior on opacity { NumberAnimation { duration: 200 } }

            // Thirteen slices, whatever the size of the list. Each keeps its
            // wallpaper while the strip moves, and takes the next one round
            // when it is out of sight at the far end.
            Repeater {
                model: root.visible && !root.gridded ? 13 : 0

                Slice {
                    id: slice

                    required property int index
                    readonly property int first: Math.round(root.shown) - 6
                    readonly property int place: slice.first + ((slice.index - slice.first) % 13 + 13) % 13

                    distance: slice.place - root.shown
                    centre: root.screenWidth / 2
                    unit: root.unit
                    density: root.modelData?.devicePixelRatio ?? 1
                    entry: root.list[root.indexAt(slice.place)] ?? null
                    chosen: slice.place === root.place
                    progress: {
                        const download = WorkshopState.progress[slice.entry?.id ?? ""];
                        return download && download.size > 0 ? download.received / download.size
                            : download ? 0 : -1;
                    }
                    marker: !slice.entry ? ""
                        : root.workshop ? (slice.entry.downloaded ? "done" : "")
                        : (slice.entry.workshop ? "workshop" : "")
                    opacity: root.workshop
                        ? (slice.entry ? Math.max(0, Math.min(1, 6 - Math.abs(slice.distance))) : 0)
                        : Math.max(0, Math.min(1, slice.distance > 0
                            ? root.reachRight + 1 - slice.distance : root.reachLeft + 1 + slice.distance))

                    onPicked: {
                        if (slice.chosen)
                            root.apply(false);
                        else
                            root.go(slice.place);
                    }
                }
            }
        }

        // ---- the other layouts: many at once ----

        Board {
            id: board

            visible: root.gridded && root.visible
            anchors.fill: parent
            layout: root.gridded ? root.layout : "grid"
            list: root.list
            chosen: root.chosen
            unit: root.unit
            density: root.modelData?.devicePixelRatio ?? 1
            areaTop: head.y + head.height + 2 * root.unit
            areaBottom: plate.y - 2 * root.unit
            opacity: root.workshop && WorkshopState.searching ? 0.45 : 1
            progressOf: entry => {
                const download = WorkshopState.progress[entry?.id ?? ""];
                return download && download.size > 0 ? download.received / download.size : download ? 0 : -1;
            }
            markerOf: entry => root.workshop ? (entry.downloaded ? "done" : "") : (entry.workshop ? "workshop" : "")
            onPicked: index => {
                if (index === root.chosen)
                    root.apply(false);
                else
                    root.go(index);
            }

            Behavior on opacity { NumberAnimation { duration: 200 } }
        }

        // ---- above the strip: the tabs and, on the Workshop, the search ----

        Column {
            id: head

            x: Math.round((parent.width - width) / 2)
            y: Math.round(root.gridded ? 2.2 * root.unit : root.stripTop - 2.4 * root.unit - height)
            spacing: 14

            // The tabs, and beside them the monitor it goes on.
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 10

                Rectangle {
                    width: tabs.implicitWidth + 6
                    height: tabs.implicitHeight + 6
                    radius: 11
                    color: Qt.rgba(13 / 255, 14 / 255, 18 / 255, 0.62)

                    Row {
                        id: tabs

                        x: 3
                        y: 3

                        Repeater {
                            model: [{ mode: "collection", label: "Collection" }, { mode: "workshop", label: "Workshop" }]

                            Rectangle {
                                id: tab

                                required property var modelData
                                readonly property bool lit: root.mode === tab.modelData.mode

                                width: tabLabel.implicitWidth + 32
                                height: tabLabel.implicitHeight + 16
                                radius: 8
                                color: tab.lit ? Mac.film3 : "transparent"

                                Label {
                                    id: tabLabel

                                    anchors.centerIn: parent
                                    text: tab.modelData.label
                                    size: 13.5
                                    font.weight: tab.lit ? Font.DemiBold : Font.Medium
                                    opacity: tab.lit ? 1 : 0.72
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.switchTo(tab.modelData.mode)
                                }
                            }
                        }
                    }
                }

                // The monitor Enter puts it on, when there is more than one.
                Rectangle {
                    visible: root.manyScreens
                    width: screenRow.implicitWidth + 6
                    height: screenRow.implicitHeight + 6
                    radius: 11
                    color: Qt.rgba(13 / 255, 14 / 255, 18 / 255, 0.62)

                    Row {
                        id: screenRow

                        x: 3
                        y: 3

                        Repeater {
                            model: [null, ...root.screens]

                            Rectangle {
                                id: pick

                                required property var modelData
                                readonly property string name: pick.modelData?.name ?? ""
                                readonly property bool lit: root.target === pick.name

                                width: pickRow.implicitWidth + 28
                                height: tabs.implicitHeight
                                radius: 8
                                color: pick.lit ? Mac.film3 : "transparent"

                                Row {
                                    id: pickRow

                                    anchors.centerIn: parent
                                    spacing: 7

                                    // Every monitor, or this one, drawn to its own shape.
                                    Repeater {
                                        model: pick.modelData ? [pick.modelData] : root.screens

                                        Rectangle {
                                            id: glyph

                                            required property var modelData
                                            readonly property real long: 15
                                            readonly property bool upright: glyph.modelData.height > glyph.modelData.width

                                            anchors.verticalCenter: parent.verticalCenter
                                            width: glyph.upright ? glyph.long * 0.6 : glyph.long
                                            height: glyph.upright ? glyph.long : glyph.long * 0.6
                                            radius: 2
                                            color: "transparent"
                                            border.width: 1.5
                                            border.color: Qt.rgba(1, 1, 1, pick.lit ? 0.95 : 0.6)
                                        }
                                    }

                                    Label {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: pick.modelData
                                            ? (pick.modelData.model && pick.modelData.model !== "Unknown"
                                                ? pick.modelData.model : pick.name)
                                            : root.screens.length === 2 ? "Both" : "All"
                                        size: 13.5
                                        font.weight: pick.lit ? Font.DemiBold : Font.Medium
                                        opacity: pick.lit ? 1 : 0.72
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.target = pick.name
                                }
                            }
                        }
                    }
                }
            }

            Row {
                visible: root.workshop
                spacing: 10

                Rectangle {
                    width: Math.min(34 * root.unit, root.screenWidth - 220)
                    height: 44
                    radius: 12
                    color: Qt.rgba(13 / 255, 14 / 255, 18 / 255, 0.62)
                    border.width: 1
                    border.color: search.activeFocus ? Theme.primary : Mac.edge

                    Symbol {
                        id: lens

                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        name: "search"
                        size: 16
                        color: Mac.faint
                    }

                    TextInput {
                        id: search

                        x: lens.x + lens.width + 10
                        width: parent.width - x - found.width - 28
                        anchors.verticalCenter: parent.verticalCenter
                        color: Mac.ink
                        selectionColor: Theme.primary
                        selectedTextColor: Theme.textOnPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Mac.px(15)
                        clip: true
                        onTextEdited: WorkshopState.setQuery(search.text)
                        onTextChanged: if (search.text === "" && WorkshopState.query !== "")
                            WorkshopState.setQuery("")

                        // The arrows move through the results, not the cursor:
                        // the search is a few words, the results are the point.
                        Keys.onEscapePressed: root.back()
                        Keys.onLeftPressed: root.go(root.place - 1)
                        Keys.onUpPressed: root.go(root.place - root.rowStep)
                        Keys.onRightPressed: root.go(root.place + 1)
                        Keys.onDownPressed: root.go(root.place + root.rowStep)
                        Keys.onReturnPressed: event => root.apply((event.modifiers & Qt.ShiftModifier) !== 0)
                        Keys.onEnterPressed: event => root.apply((event.modifiers & Qt.ShiftModifier) !== 0)
                        Keys.onTabPressed: root.switchTo("collection")
                        Keys.onBacktabPressed: root.switchTo("collection")
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_F && (event.modifiers & Qt.ControlModifier)) {
                                root.filtersOpen = !root.filtersOpen;
                                event.accepted = true;
                            } else {
                                root.shortcut(event);
                            }
                        }

                        Label {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: search.text === ""
                            text: "Search the Workshop"
                            size: 15
                            color: Mac.faint
                        }
                    }

                    Label {
                        id: found

                        anchors.right: parent.right
                        anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        size: 12.5
                        color: Mac.faint
                        text: WorkshopState.searching ? "Searching…" : root.browsing
                    }
                }

                PillButton {
                    width: 88
                    height: 44
                    text: root.filtersOpen ? "Done" : "Filters"
                    onClicked: root.filtersOpen = !root.filtersOpen
                }
            }
        }

        // ---- the filters, under the search ----

        Rectangle {
            visible: root.workshop && root.filtersOpen
            z: 5
            x: Math.round((parent.width - width) / 2)
            y: head.y + head.height + 12
            width: filters.implicitWidth + 40
            height: filters.implicitHeight + 40
            radius: 16
            color: Qt.rgba(28 / 255, 30 / 255, 38 / 255, 0.94)
            border.width: 1
            border.color: Mac.edge

            // Clicks inside do not close it.
            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: filters

                x: 20
                y: 20
                spacing: 14

                Repeater {
                    model: [
                        { label: "Sort", kind: "sort" },
                        { label: "Trending over", kind: "days" },
                        { label: "Resolution", kind: "resolution" },
                        { label: "Genre", kind: "genre" }
                    ]

                    Row {
                        id: filterRow

                        required property var modelData

                        spacing: 14
                        // Typed words are ranked by how well they match, so a
                        // trend window means nothing then.
                        visible: filterRow.modelData.kind !== "days"
                            || (WorkshopState.sort === "trend" && WorkshopState.query.trim() === "")

                        Label {
                            width: 110
                            anchors.verticalCenter: parent.verticalCenter
                            text: filterRow.modelData.label
                            size: 12.5
                            color: Mac.faint
                        }

                        Flow {
                            width: 34 * root.unit
                            spacing: 6

                            Repeater {
                                model: filterRow.modelData.kind === "sort" ? WorkshopState.sorts
                                    : filterRow.modelData.kind === "days" ? WorkshopState.windows
                                    : filterRow.modelData.kind === "resolution" ? WorkshopState.resolutions
                                    : WorkshopState.genres.map(g => ({ value: g, label: g }))

                                Chip {
                                    id: choice

                                    required property var modelData
                                    readonly property string kind: filterRow.modelData.kind

                                    text: choice.modelData.label
                                    selected: choice.kind === "sort" ? WorkshopState.sort === choice.modelData.value
                                        : choice.kind === "days" ? WorkshopState.days === choice.modelData.value
                                        : choice.kind === "resolution" ? WorkshopState.resolution === choice.modelData.value
                                        : WorkshopState.tags.includes(choice.modelData.value)
                                    onPicked: {
                                        if (choice.kind === "sort")
                                            WorkshopState.setSort(choice.modelData.value);
                                        else if (choice.kind === "days")
                                            WorkshopState.setDays(choice.modelData.value);
                                        else if (choice.kind === "resolution")
                                            WorkshopState.setResolution(choice.modelData.value);
                                        else
                                            WorkshopState.toggleTag(choice.modelData.value);
                                    }
                                }
                            }
                        }
                    }
                }

                Row {
                    spacing: 14

                    Label {
                        width: 110
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Mature"
                        size: 12.5
                        color: Mac.faint
                    }

                    Switch {
                        checked: WorkshopState.mature

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: WorkshopState.setMature(!WorkshopState.mature)
                        }
                    }

                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: WorkshopState.mature ? "Shown" : "Hidden"
                        size: 12.5
                        color: Mac.faint
                    }
                }
            }
        }

        // ---- under the strip: what the one in the middle is ----

        Rectangle {
            id: plate

            x: Math.round((parent.width - width) / 2)
            y: Math.round(root.gridded ? hints.y - height - 1.6 * root.unit
                : root.stripTop + root.stripHeight + 2.4 * root.unit)
            width: Math.min(caption.implicitWidth + 34, parent.width - 28)
            height: caption.implicitHeight + 14
            radius: Math.min(20, height / 2)
            color: Qt.rgba(13 / 255, 14 / 255, 18 / 255, 0.72)

            Row {
                id: caption

                x: 17
                y: 7
                spacing: 10

                Label {
                    width: Math.min(implicitWidth, root.screenWidth / 2)
                    text: root.current?.name ?? root.emptyText
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Label {
                    visible: root.current !== null && root.detail !== ""
                    width: Math.min(implicitWidth, root.screenWidth / 3)
                    text: root.detail
                    font.weight: Font.DemiBold
                    opacity: 0.65
                    elide: Text.ElideRight
                }
            }
        }

        // The download in the middle, as a bar under its name.
        Rectangle {
            visible: root.workshop && root.downloadOf !== null && (root.downloadOf?.size ?? 0) > 0
            x: Math.round((parent.width - width) / 2)
            y: plate.y + plate.height + 12
            width: 16 * root.unit
            height: 5
            radius: height / 2
            color: Mac.film2

            Rectangle {
                width: parent.width * Math.min(1, (root.downloadOf?.received ?? 0) / Math.max(1, root.downloadOf?.size ?? 1))
                height: parent.height
                radius: parent.radius
                color: Theme.primary

                Behavior on width { NumberAnimation { duration: 400 } }
            }
        }

        // What the keys do here, and the way to the other tab.
        Row {
            id: hints

            z: 4
            x: Math.round((parent.width - width) / 2)
            y: Math.round(root.screenHeight - height - 2.6 * root.unit)
            spacing: 22

            Repeater {
                model: root.workshop
                    ? [[root.arrows, "Browse"], ["Enter", "Download and put on"], ["Shift Enter", "Download only"],
                       ["Ctrl F", "Filters"], ...(root.manyScreens ? [["Ctrl S", "Screen"]] : []), ["Ctrl ,", "Settings"], ["Tab", "Collection"],
                       ["Esc", WorkshopState.downloading !== "" && root.downloadOf ? "Cancel the download" : "Close"]]
                    : [[root.arrows, "Browse"], ["Enter", "Put on"],
                       ...(root.current?.workshop ? [["Del", "Remove"]] : []),
                       ...(root.manyScreens ? [["Ctrl S", "Screen"]] : []),
                       ["Ctrl ,", "Settings"], ["Tab", "Find more on the Workshop"], ["Esc", "Close"]]

                Row {
                    id: hint

                    required property var modelData

                    spacing: 6

                    Label {
                        text: hint.modelData[0]
                        size: 12.5
                        font.weight: Font.Bold
                    }

                    Label {
                        text: hint.modelData[1]
                        size: 12.5
                        color: Mac.faint
                    }
                }
            }
        }

        // ---- the gear, top right: rotation and layout ----

        RoundButton {
            id: gear

            z: 7
            x: parent.width - width - 1.6 * root.unit
            y: Math.round(2.2 * root.unit)
            width: 44
            height: 44
            symbol: "gear"
            symbolSize: 20
            fill: Qt.rgba(13 / 255, 14 / 255, 18 / 255, 0.62)
            hoverFill: Qt.rgba(40 / 255, 42 / 255, 50 / 255, 0.8)
            border.width: 1
            border.color: root.settingsOpen ? Theme.primary : Mac.edge
            onClicked: root.settingsOpen = !root.settingsOpen
        }

        CarouselSettings {
            visible: root.settingsOpen
            z: 7
            x: gear.x + gear.width - width
            y: gear.y + gear.height + 10
        }

        // ---- a download finished ----

        Rectangle {
            visible: root.toast !== ""
            x: Math.round((parent.width - width) / 2)
            y: Math.round(1.6 * root.unit)
            width: toastRow.implicitWidth + 32
            height: toastRow.implicitHeight + 20
            radius: 12
            color: Qt.rgba(28 / 255, 30 / 255, 38 / 255, 0.9)
            border.width: 1
            border.color: Mac.edge

            Row {
                id: toastRow

                anchors.centerIn: parent
                spacing: 10

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    width: 10
                    height: 10
                    radius: 5
                    color: Mac.green
                }

                Label {
                    text: root.toast
                    size: 13.5
                }
            }
        }

        // ---- steamcmd lost its session ----

        Rectangle {
            visible: WorkshopState.needsLogin
            z: 6
            anchors.centerIn: parent
            width: 34 * root.unit
            height: dialog.implicitHeight + 56
            radius: 20
            color: Qt.rgba(28 / 255, 30 / 255, 38 / 255, 0.96)
            border.width: 1
            border.color: Mac.edge

            MouseArea {
                anchors.fill: parent
            }

            Column {
                id: dialog

                x: 28
                y: 28
                width: parent.width - 56
                spacing: 14

                Label {
                    width: parent.width
                    text: "Steam needs you to sign in again"
                    size: 20
                    font.weight: Font.Bold
                    wrapMode: Text.Wrap
                }

                Label {
                    width: parent.width
                    text: "steamcmd's saved session has expired, so nothing can be downloaded until you sign in. "
                        + "That happens in a terminal: your password and Steam Guard code never pass through the desktop."
                    size: 14
                    color: Mac.faint
                    wrapMode: Text.Wrap
                    lineHeight: 1.2
                }

                Row {
                    spacing: 10

                    PillButton {
                        height: 42
                        primary: true
                        text: "Open a terminal"
                        onClicked: WorkshopState.login()
                    }

                    PillButton {
                        height: 42
                        text: "Not now"
                        onClicked: WorkshopState.needsLogin = false
                    }
                }
            }
        }
    }
}
