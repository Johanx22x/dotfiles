pragma Singleton

import Quickshell
import QtQuick
import qs
import qs.modules

// What more than one file of this theme needs to agree on. Colours come from
// Theme; the only ones written here are the ones that mean the same over any
// wallpaper: the black of the notch and the red, amber and green of a reading.
Singleton {
    id: root

    // What the bar and the notch are drawn for is a height of 34. Anything in them
    // grows by this.
    readonly property real barScale: Theme.barHeight / 34
    readonly property bool clearBar: Themes.option("bar") === "clear"
    readonly property bool frosted: Themes.option("frost") !== false
    // LIVE GLASS: the compositor blurs what is behind each pane, instead of the
    // pane drawing a blurred still of the wallpaper (components/Frost.qml). niri
    // only: its blur is xray, so what it blurs is the wallpaper layer -- the
    // same thing Frost shows -- but the one on screen, so a video wallpaper moves
    // behind the glass rather than wearing one frame. Measured on 2026-12-17
    // with skwd-wall-vk: the blurred patch changes 20-30 levels on average
    // between captures 0.7 s apart. Hyprland is left on Frost until it has been
    // checked the same way.
    readonly property bool liveGlass: root.frosted && Compositor.flavor === "niri"
    // How far the transparency dial is from where it starts. The glass here
    // was drawn at the dial's default, so every pane's tint is that tint times
    // this: at the default nothing changes, and moving the dial moves the bar,
    // the dock, the widgets and the panels together, each keeping its weight
    // against the others. It used to be pinned at 66% by the theme, which left
    // the dial moving every window but the shell.
    readonly property real glassScale: Config.opacity / Config.opacityDefault

    function glassAlpha(density: real): real {
        return Math.max(0, Math.min(1, density * root.glassScale));
    }
    readonly property bool tiles: Themes.option("tiles") !== false
    readonly property int dockSize: Themes.option("dockSize") ?? 54
    readonly property real dockZoom: (Themes.option("dockZoom") ?? 175) / 100
    readonly property bool dockHides: Themes.option("dockHides") === true
    readonly property bool dockBounces: Themes.option("dockBounces") !== false
    readonly property string widgetStyle: Themes.option("widgets") ?? "glass"
    readonly property int widgetSize: Themes.option("widgetSize") ?? 128
    readonly property string carouselLayout: Themes.option("carousel") ?? "slices"

    // The strip a dock keeps for itself: the plate, the gap under it and the
    // gap above it.
    readonly property int dockRoom: root.dockSize + 44

    readonly property color ink: "#ffffff"
    readonly property color dim: Theme.textOnSurfaceVariant
    readonly property color faint: Qt.rgba(1, 1, 1, 0.6)
    readonly property color film: Qt.rgba(1, 1, 1, 0.08)
    readonly property color film2: Qt.rgba(1, 1, 1, 0.15)
    readonly property color film3: Qt.rgba(1, 1, 1, 0.24)
    readonly property color edge: Qt.rgba(1, 1, 1, 0.14)
    readonly property color line: Qt.rgba(1, 1, 1, 0.1)
    // The second line of a widget: a date under the hour, a reading's unit.
    readonly property color quiet: Qt.rgba(1, 1, 1, 0.66)

    // The light things drawn over the glass: the face of the small clock and
    // the round buttons of the edit mode.
    readonly property color paper: "#f2f3f8"
    readonly property color chip: "#e9ebf5"
    readonly property color chipInk: "#14151d"

    readonly property color red: "#ff453a"
    readonly property color amber: "#ff9f0a"
    readonly property color green: "#30d158"

    // Sizes are written as the drawing has them and follow the size of the
    // interface font, whose default is 11.
    function px(size: real): int {
        return Math.max(1, Math.round(size * Theme.fontSize / 11));
    }

    readonly property var easeOut: [0.22, 0.9, 0.3, 1, 1, 1]
    readonly property var spring: [0.3, 1.25, 0.45, 1, 1, 1]

    function clock(seconds: real): string {
        const s = Math.max(0, Math.floor(seconds));
        return `${Math.floor(s / 60)}:${String(s % 60).padStart(2, "0")}`;
    }

    // Outlines on a 24 by 24 grid, drawn by components/Symbol.qml.
    readonly property var symbols: ({
        wifi: "M2 9a15 15 0 0 1 20 0M5 13a10 10 0 0 1 14 0M8.5 16.5a5 5 0 0 1 7 0M12 20h0.01",
        wifiOff: "M2 9a15 15 0 0 1 20 0M5 13a10 10 0 0 1 14 0M8.5 16.5a5 5 0 0 1 7 0M12 20h0.01M3 3l18 18",
        wired: "M12 3v6M8 9h8v5H8zM12 14v3M5 21v-4h14v4",
        bluetooth: "M7 7l10 10-5 4V3l5 4L7 17",
        moon: "M20 14A8 8 0 1 1 10 4a7 7 0 0 0 10 10z",
        sun: "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2v2M12 20v2M2 12h2M20 12h2M5 5l1.5 1.5M17.5 17.5L19 19M19 5l-1.5 1.5M6.5 17.5L5 19",
        volume: "M4 9v6h4l5 4V5L8 9zM17 9a4 4 0 0 1 0 6",
        muted: "M4 9v6h4l5 4V5L8 9zM17 9l5 6M22 9l-5 6",
        display: "M3 4h18v12H3zM8 20h8",
        window: "M3 5h18v14H3zM3 9h18",
        region: "M4 8V4h4M16 4h4v4M20 16v4h-4M8 20H4v-4",
        replay: "M4 12a8 8 0 1 0 3-6M4 4v4h4",
        timer: "M12 5a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 9v4l2 2M9 2h6",
        shelf: "M3 13h5l2 3h4l2-3h5M3 13l3-8h12l3 8v6H3z",
        previous: "M18 5l-9 7 9 7zM5 5v14",
        pause: "M9 6v12M15 6v12",
        play: "M8 5l11 7-11 7z",
        next: "M6 5l9 7-9 7zM19 5v14",
        back: "M15 5l-7 7 7 7",
        forward: "M9 5l7 7-7 7",
        headset: "M4 15v-3a8 8 0 0 1 16 0v3M4 14h3v6H4zM17 14h3v6h-3z",
        microphone: "M12 3a3 3 0 0 0-3 3v5a3 3 0 0 0 6 0V6a3 3 0 0 0-3-3zM6 11a6 6 0 0 0 12 0M12 17v4",
        plus: "M12 6v12M6 12h12",
        minus: "M5 12h14",
        gamepad: "M7 8h10a5 5 0 0 1 4 8l-3-2H6l-3 2a5 5 0 0 1 4-8z",
        mouse: "M12 3a6 6 0 0 1 6 6v6a6 6 0 0 1-12 0V9a6 6 0 0 1 6-6zM12 7v3",
        keyboard: "M3 7h18v10H3zM7 14h10",
        hot: "M12 3c3 4 6 6 6 10a6 6 0 0 1-12 0c0-2 1-3 2-4 1 2 2 2 2 2 1-3 0-5 2-8z",
        camera: "M4 8h3l2-3h6l2 3h3v11H4zM12 10a3.5 3.5 0 1 0 0 7 3.5 3.5 0 0 0 0-7z",
        search: "M11 4a7 7 0 1 0 0 14 7 7 0 0 0 0-14zM16.5 16.5L21 21",
        controls: "M8 4h8a4 4 0 0 1 0 8H8a4 4 0 0 1 0-8zM8 12h8a4 4 0 0 1 0 8H8a4 4 0 0 1 0-8zM8 8h0.01M16 16h0.01",
        close: "M5 5l14 14M19 5L5 19",
        check: "M5 12l5 5 9-10",
        file: "M6 3h8l5 5v13H6zM14 3v5h5",
        power: "M12 3v9M6 7a8 8 0 1 0 12 0",
        update: "M12 19V6M6 11l6-6 6 6M5 21h14",
        gear: "M12 8a4 4 0 1 0 0 8 4 4 0 0 0 0-8zM12 2v3M12 19v3M2 12h3M19 12h3M5 5l2 2M17 17l2 2M19 5l-2 2M7 17l-2 2",
        clock: "M12 4a8 8 0 1 0 0 16 8 8 0 0 0 0-16zM12 8v4l3 2",
        calendar: "M4 6h16v15H4zM4 10h16M8 3v4M16 3v4",
        note: "M9 18V5l10-2v13M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0zM19 16a3 3 0 1 1-6 0 3 3 0 0 1 6 0z",
        cpu: "M7 7h10v10H7zM10 3v4M14 3v4M10 17v4M14 17v4M3 10h4M3 14h4M17 10h4M17 14h4",
        battery: "M3 8h15v9H3zM21 11v3",
        bell: "M6 9a6 6 0 0 1 12 0c0 6 2 7 2 7H4s2-1 2-7M10 20h4",
        lock: "M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3",
        go: "M5 12h14M13 6l6 6-6 6",
        clipboard: "M8 4h8v3H8zM6 5H5v16h14V5h-1",
        branch: "M6 3v12M18 3a3 3 0 1 1 0 6a3 3 0 1 1 0-6M6 15a3 3 0 1 1 0 6a3 3 0 1 1 0-6M18 9a9 9 0 0 1-9 9"
    })

    // The symbol of a battery entry, by the glyph the core picked for it.
    function deviceSymbol(glyph: string): string {
        switch (glyph) {
        case Icons.mouse:      return "mouse";
        case Icons.keyboard:   return "keyboard";
        case Icons.headset:
        case Icons.headphones: return "headset";
        case Icons.gamepad:    return "gamepad";
        case Icons.bluetooth:  return "bluetooth";
        }
        return "battery";
    }

    function batteryColor(entry: var): color {
        return entry?.level === "low" || entry?.level === "critical" ? root.amber : root.green;
    }

    // The Arch logo, filled, on the same grid.
    readonly property string arch: "M12 2c-.9 2.200-1.450 3.640-2.450 5.780.610.650 1.370 1.410 2.590 2.260-1.310-.540-2.210-1.080-2.880-1.640C7.970 11.080 5.970 14.900 1.900 22.200c3.200-1.850 5.670-2.980 7.980-3.420a5.900 5.900 0 0 1-.15-1.370v-.100c.050-2.050 1.120-3.620 2.390-3.520 1.260.110 2.240 1.860 2.190 3.910-.010.390-.050.760-.130 1.100 2.280.450 4.730 1.580 7.880 3.400-.620-1.150-1.180-2.180-1.700-3.160-.830-.640-1.690-1.480-3.450-2.380 1.210.310 2.080.680 2.750 1.080C14.310 7.880 13.900 6.640 12 2z"

}
