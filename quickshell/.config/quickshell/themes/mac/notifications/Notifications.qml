pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import QtQuick
import qs
import qs.components
import qs.modules
import qs.modules.notifications
import qs.themes.mac
import "../components" as Mine

// Banners, under the menu bar at the right. Three at most: the rest are in the
// notification centre, and a column of eight is not read by anybody. One under
// the pointer waits for it to leave.
PanelWindow {
    id: root

    required property var modelData

    readonly property int gap: 12
    readonly property var notes: [...NotificationDaemon.tracked.values].reverse().slice(0, 3)

    screen: modelData
    color: "transparent"
    visible: root.notes.length > 0 && !(Surfaces.popoutScreens[root.modelData?.name ?? ""] ?? false)
    implicitWidth: Theme.notificationWidth + root.gap * 2
    implicitHeight: stack.implicitHeight + root.gap * 2 + 24
    exclusionMode: ExclusionMode.Normal
    exclusiveZone: 0

    WlrLayershell.namespace: "quickshell-notifications"
    // The panes in this window that want the compositor's blur: modules/BlurRegions.qml.
    BackgroundEffect.blurRegion: Region { regions: BlurRegions.of(root, BlurRegions.revision) }
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    anchors {
        top: true
        right: true
    }

    mask: Region {
        item: stack
    }

    Column {
        id: stack

        x: root.gap
        y: 10
        width: Theme.notificationWidth
        spacing: Theme.notificationGap

        move: Transition {
            NumberAnimation { property: "y"; duration: 260; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut }
        }

        Repeater {
            model: ScriptModel {
                values: root.notes
            }

            Item {
                id: banner

                required property Notification modelData

                width: stack.width
                height: card.height

                // The hold belongs to the core's clock, so a banner that goes
                // away under the pointer must not leave one behind.
                HoverHandler {
                    onHoveredChanged: NotificationDaemon.hold(banner.modelData, hovered || card.expanded)
                }

                Item {
                    id: moving

                    width: parent.width
                    height: parent.height

                    Mine.Glass {
                        anchors.fill: parent
                        screen: root.modelData
                        screenX: (root.modelData?.width ?? 0) - root.width + stack.x
                        screenY: Theme.barHeight + stack.y + banner.y
                        radius: Theme.notificationRadius
                    }

                    NotificationCard {
                        id: card

                        width: parent.width
                        height: implicitHeight
                        notification: banner.modelData
                    }

                    NumberAnimation on x {
                        from: Theme.notificationWidth * 1.1
                        to: 0
                        duration: 420
                        easing.type: Easing.Bezier
                        easing.bezierCurve: Mac.easeOut
                    }
                }
            }
        }
    }
}
