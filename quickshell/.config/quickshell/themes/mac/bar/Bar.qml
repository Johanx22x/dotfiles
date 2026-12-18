pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import QtQuick
import QtQuick.Shapes
import qs
import qs.components as Core
import qs.modules
import qs.modules.bar
import qs.modules.clock
import qs.modules.desktop
import qs.modules.lock
import qs.modules.notifications
import qs.modules.settings
import qs.modules.shelf
import qs.modules.wallpaper
import qs.modules.powermenu
import qs.modules.cheatsheet
import qs.modules.launcher
import qs.modules.dock
import qs.themes.mac
import "../components"
import "../island"
import "../notifications"

// The menu bar, with the notch in the middle of it.
//
// THE WINDOW IS TALLER THAN THE BAR and keeps only the bar's height for itself:
// the notch grows below it for a song or a headset, and a second window for it
// would be ordered against this one by whoever was mapped last. The mask leaves
// everything under the strip to what is behind.
PanelWindow {
    id: root

    required property var modelData

    readonly property string screenName: root.modelData?.name ?? ""
    readonly property string screenKey: Config.screenKey(root.modelData)
    readonly property real sideRoom: (root.width - notch.width) / 2 - 22

    function widget(name: string): bool {
        return Config.barWidget(root.screenKey, name);
    }

    screen: modelData
    color: "transparent"
    implicitHeight: Math.ceil(94 * Mac.barScale)
    exclusiveZone: Theme.barHeight

    WlrLayershell.namespace: "quickshell-bar"
    // The panes in this window that want the compositor's blur: modules/BlurRegions.qml.
    BackgroundEffect.blurRegion: Region { regions: BlurRegions.of(root, BlurRegions.revision) }
    WlrLayershell.layer: WlrLayer.Top

    anchors {
        top: true
        left: true
        right: true
    }

    mask: Region {
        item: strip
    }

    Item {
        id: strip

        width: parent.width
        height: Theme.barHeight
    }

    Glass {
        anchors.fill: strip
        visible: !Mac.clearBar
        screen: root.modelData
        radius: 0
        border: false
        shadow: false
        tint: Theme.surface
        density: 0.5
    }

    Rectangle {
        width: parent.width
        height: Theme.barHeight + 16
        visible: Mac.clearBar
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.rgba(0, 0, 0, 0.45) }
            GradientStop { position: 1; color: "transparent" }
        }
    }

    // ---------------- Left ----------------------------------------------

    Row {
        id: leftRow

        x: 8
        height: Theme.barHeight
        spacing: 1

        BarButton {
            id: logo

            visible: root.widget("logo")
            open: panes.isOpen && panes.contentComponent === systemMenu
            onClicked: panes.toggleAt(8 + 168, systemMenu)

            Item {
                anchors.verticalCenter: parent?.verticalCenter
                width: 17
                height: 17

                Shape {
                    width: 24
                    height: 24
                    scale: 17 / 24
                    transformOrigin: Item.TopLeft
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        strokeWidth: -1
                        fillColor: Mac.ink

                        PathSvg { path: Mac.arch }
                    }
                }
            }
        }

        BarButton {
            id: app

            readonly property var window: {
                const window = Compositor.activeWindow;
                return window && window.output === root.screenName ? window : null;
            }
            readonly property string appId: app.window ? DockState.idOf(app.window.appId) : ""
            readonly property string name: app.appId !== ""
                ? DockState.entryOf(app.appId)?.name ?? app.window.title : "Desktop"

            visible: root.widget("activeWindow")
            open: panes.isOpen && panes.contentComponent === appMenu
            onClicked: panes.toggleAt(leftRow.x + app.x + 168, appMenu)

            Label {
                height: 26
                width: Math.min(implicitWidth, Math.max(60, (root.sideRoom - logo.width - workspaces.width - 40) / Mac.barScale))
                text: app.name
                font.weight: Font.Bold
            }
        }

        Workspaces {
            id: workspaces

            leftPadding: 6
            screen: root.modelData
        }
    }

    // ---------------- Right ---------------------------------------------

    Row {
        id: rightRow

        anchors.right: parent.right
        anchors.rightMargin: 8
        height: Theme.barHeight
        spacing: 1

        Row {
            id: tray

            height: parent.height
            spacing: 1
            // Counted and not measured: a hidden row measures nothing, so asking it
            // for its width would have it decide on itself.
            visible: root.widget("tray") && trayIcons.count > 0
                && trayIcons.count * (32 * Mac.barScale + 1) + fixed.implicitWidth < root.sideRoom

            Repeater {
                id: trayIcons

                model: SystemTray.items

                BarButton {
                    id: trayButton

                    required property SystemTrayItem modelData

                    implicitWidth: 32 * Mac.barScale
                    onClicked: mouse => {
                        const item = trayButton.modelData;
                        if (mouse.button !== Qt.RightButton && !item.onlyMenu) {
                            item.activate();
                            return;
                        }
                        // No D-Bus menu: the item may draw its own (Wine's do).
                        if (!item.hasMenu) {
                            const at = trayButton.mapToGlobal(mouse.x, mouse.y);
                            TrayItems.openOwnMenu(item, at.x, at.y);
                            return;
                        }
                        root.trayHandle = item.menu;
                        panes.toggleAt(trayButton.mapToItem(null, trayButton.width / 2, 0).x, trayMenu);
                    }

                    Image {
                        anchors.verticalCenter: parent?.verticalCenter
                        width: 17
                        height: 17
                        sourceSize: Qt.size(64, 64)
                        mipmap: true
                        source: Icons.resolve(trayButton.modelData.icon)
                        opacity: trayButton.modelData.status === Status.Passive ? 0.5 : 1
                    }
                }
            }
        }

        Row {
            id: fixed

            height: parent.height
            spacing: 1

            BarButton {
                visible: root.widget("battery") && Batteries.system !== null

                Symbol {
                    anchors.verticalCenter: parent?.verticalCenter
                    name: "battery"
                    size: 17
                }
                Label {
                    height: 26
                    text: `${Batteries.system?.charge ?? 0}%`
                    size: 13
                }
            }

            BarButton {
                visible: root.widget("keyboardLayout")
                onClicked: Config.cycleKeyboardLayout()

                Label {
                    height: 26
                    text: Config.keyboardLayout.slice(0, 2).toUpperCase()
                    size: 13
                    font.weight: Font.DemiBold
                }
            }

            BarButton {
                open: Panels.isOn("dashboard", root.screenName) && MacState.page === "wifi"
                onClicked: Connectivity.hasWifi ? MacState.openControls(root.screenName, "wifi")
                    : SettingsState.openPage("network")

                Symbol {
                    anchors.verticalCenter: parent?.verticalCenter
                    name: Connectivity.wired ? "wired" : Connectivity.wifiOn ? "wifi" : "wifiOff"
                    size: 17
                    opacity: Connectivity.online ? 1 : 0.5
                }
            }

            BarButton {
                onClicked: LauncherState.toggle()

                Symbol {
                    anchors.verticalCenter: parent?.verticalCenter
                    name: "search"
                    size: 16
                }
            }

            BarButton {
                id: controls

                open: Panels.isOn("dashboard", root.screenName) && MacState.page !== "wifi"
                onClicked: MacState.openControls(root.screenName, "main")

                Symbol {
                    anchors.verticalCenter: parent?.verticalCenter
                    name: "controls"
                    size: 17
                }

                DropArea {
                    parent: controls
                    anchors.fill: parent
                    // A file held over the icon opens the shelf to take it.
                    onEntered: drag => {
                        if (!drag.hasUrls)
                            return;
                        MacState.page = "shelf";
                        Panels.openOn("dashboard", root.screenName);
                    }
                    onDropped: drop => ShelfState.add(drop.urls)
                }
            }

            BarButton {
                visible: root.widget("clock")
                open: Panels.isOn("notifications", root.screenName)
                onClicked: Panels.toggleOn("notifications", root.screenName)

                Rectangle {
                    anchors.verticalCenter: parent?.verticalCenter
                    visible: NotificationState.unread > 0
                    width: 7
                    height: 7
                    radius: 3.5
                    color: Theme.primary
                }
                Label {
                    height: 26
                    visible: Config.showDate
                    text: Qt.formatDate(Time.now, "ddd d MMM")
                }
                Label {
                    height: 26
                    text: Time.text
                    font.features: ({ tnum: 1 })
                }
            }
        }

        // The wheel over this side is the volume, wherever on it.
        WheelHandler {
            acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
            onWheel: event => event.angleDelta.y > 0 ? Volume.up() : Volume.down()
        }
    }

    Notch {
        id: notch

        anchors.horizontalCenter: parent.horizontalCenter
        visible: root.widget("island") && !LockState.locked
        active: notch.visible && !Compositor.hasFullscreenOn(root.screenName)
    }

    // ---------------- What hangs from it ----------------------------------

    property var trayHandle: null

    Core.Popout {
        id: panes

        modelData: root.modelData
    }

    Core.PanelBinding {
        panel: "dashboard"
        popout: panes
        content: controlCentre
        anchorX: () => root.width
    }

    Core.PanelBinding {
        panel: "notifications"
        popout: panes
        content: notificationCentre
        anchorX: () => root.width
    }

    Component {
        id: controlCentre

        ControlCentre {}
    }

    Component {
        id: notificationCentre

        NotificationCentre {}
    }

    component BarMenu: Item {
        property string side: "left"
        readonly property int radius: 12
        property alias entries: list.entries

        implicitWidth: list.implicitWidth
        implicitHeight: list.implicitHeight

        MenuList {
            id: list

            onChosen: panes.close()
        }
    }

    Component {
        id: systemMenu

        BarMenu {
            entries: [
                { text: "About this computer", run: () => SettingsState.openPage("about") },
                {},
                { text: "System settings", run: () => SettingsState.isOpen = true },
                { text: "Search apps", run: () => LauncherState.open() },
                { text: "Change wallpaper", run: () => WallpaperState.open() },
                { text: "Edit widgets", run: () => DesktopWidgets.edit() },
                { text: "Keyboard shortcuts", run: () => CheatsheetState.isOpen = true },
                {},
                { text: "Lock screen", run: () => LockState.lock() },
                { text: "Restart or shut down", run: () => PowerMenuState.isOpen = true },
                { text: "Log out", run: () => PowerMenuState.isOpen = true }
            ]
        }
    }

    Component {
        id: appMenu

        BarMenu {
            entries: app.appId === "" ? [
                { text: "Edit widgets", run: () => DesktopWidgets.edit() },
                { text: "Change wallpaper", run: () => WallpaperState.open() }
            ] : [
                { text: "New window", run: () => DockState.launch(app.appId) },
                DockState.pinned(app.appId)
                    ? { text: "Remove from Dock", run: () => DockState.unpin(app.appId) }
                    : { text: "Keep in Dock", run: () => DockState.pin(app.appId) },
                {},
                { text: `Quit ${app.name}`, run: () => DockState.quit(app.appId) }
            ]
        }
    }

    Component {
        id: trayMenu

        TrayMenu {
            handle: root.trayHandle
            onDone: panes.close()
        }
    }

    Connections {
        target: panes

        function onIsOpenChanged(): void {
            Surfaces.popoutOpen = panes.isOpen;
        }
    }

    Connections {
        target: Surfaces

        function onDismissPopouts(): void {
            panes.close();
        }
    }

    Connections {
        target: Actions

        function onTriggered(action: string): void {
            if (action === "edit-widgets" && root.screenName === Screens.panelScreen?.name)
                DesktopWidgets.edit();
        }
    }
}
