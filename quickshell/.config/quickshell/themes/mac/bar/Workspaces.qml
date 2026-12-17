pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.themes.mac

// One dot per workspace with something in it; the one on screen is a bar.
Row {
    id: root

    required property var screen

    readonly property var list: Compositor.workspacesOn(root.screen?.name ?? "").filter(workspace =>
        !Compositor.can("workspaceOccupancy") || workspace.windows !== 0 || workspace.active || workspace.urgent)

    visible: Compositor.can("workspaces") && root.list.length > 0

    Repeater {
        model: root.list.length

        Item {
            id: slot

            required property int index
            readonly property var workspace: root.list[slot.index] ?? null
            readonly property bool active: slot.workspace?.active === true

            implicitWidth: dot.width + 6 * Mac.barScale
            implicitHeight: Theme.barHeight

            Rectangle {
                id: dot

                anchors.centerIn: parent
                width: (slot.active ? 20 : 7) * Mac.barScale
                height: 7 * Mac.barScale
                radius: height / 2
                color: slot.workspace?.urgent ? Mac.amber : Mac.ink
                opacity: slot.active ? 1 : pointer.containsMouse ? 0.8 : 0.55

                Behavior on width {
                    NumberAnimation { duration: 300; easing.type: Easing.Bezier; easing.bezierCurve: Mac.easeOut }
                }
                Behavior on opacity { NumberAnimation { duration: 150 } }
            }

            MouseArea {
                id: pointer

                anchors.fill: parent
                hoverEnabled: true
                onClicked: if (slot.workspace)
                    Compositor.focusWorkspace(slot.workspace.id)
            }
        }
    }
}
