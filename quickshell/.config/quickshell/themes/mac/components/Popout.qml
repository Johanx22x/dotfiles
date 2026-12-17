import QtQuick
import qs
import qs.components
import qs.themes.mac

// What hangs from the menu bar: a pane under it, with a gap. The content says
// how round it is and which side it is held to, because every panel shares one
// window and the window never gets smaller.
Item {
    id: root

    required property Popout row

    readonly property int gap: 8
    readonly property var held: content.item
    readonly property bool onLeft: root.held?.side === "left"

    implicitWidth: Math.max(Theme.popoutMinWidth, content.implicitWidth)
    implicitHeight: content.implicitHeight + root.gap + 34

    Item {
        id: pane

        x: root.onLeft ? 0 : parent.width - width
        y: root.gap
        width: content.implicitWidth
        height: content.implicitHeight
        transformOrigin: root.onLeft ? Item.TopLeft : Item.TopRight

        Glass {
            anchors.fill: parent
            screen: root.row.modelData
            screenX: root.row.margins.left + root.row.width / 2 - root.width / 2 + pane.x
            screenY: Theme.barHeight + pane.y
            radius: root.held?.radius ?? 20
        }

        Loader {
            id: content

            width: content.implicitWidth
            height: content.implicitHeight
            active: root.row.isOpen
            sourceComponent: root.row.contentComponent
            onLoaded: appear.restart()
        }

        ParallelAnimation {
            id: appear

            NumberAnimation { target: pane; property: "opacity"; from: 0; to: 1; duration: 160 }
            NumberAnimation {
                target: pane
                property: "scale"
                from: 0.97
                to: 1
                duration: 240
                easing.type: Easing.Bezier
                easing.bezierCurve: Mac.easeOut
            }
        }
    }
}
