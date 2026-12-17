import QtQuick
import qs.modules.dock
import qs.themes.mac
import "../components"

// One icon of the dock. Where it goes comes from the dock; how it gets there,
// the bounces and the badge are its own.
Item {
    id: root

    required property var modelData
    required property var dock

    readonly property bool held: root.dock.dragged === root
    readonly property int badge: DockState.badges[root.modelData.id] ?? 0

    // ---------------- Place ----------------------------------------------

    property real slot: root.dock.slotX(root.modelData.id)
    property bool placed: false

    Behavior on slot {
        enabled: root.placed
        SpringAnimation { spring: 4.2; damping: 0.42; mass: 0.8; epsilon: 0.1 }
    }
    Component.onCompleted: {
        root.placed = true;
        arrival.start();
    }

    readonly property real leftEdge: root.dock.edge(root.slot)
    readonly property real rightEdge: root.dock.edge(root.slot + root.dock.cell)
    readonly property real side: root.held ? root.dock.size : (root.rightEdge - root.leftEdge) / 1.18
    readonly property real centre: root.held ? root.dock.dragX : (root.leftEdge + root.rightEdge) / 2
    readonly property real headY: root.y

    x: root.centre - width / 2
    y: root.held ? root.dock.dragY - height / 2 : root.dock.baseline - height
    z: root.held ? 5 : 1
    width: root.side
    height: root.side
    opacity: root.held && root.dock.dragOut ? 0.75 : 1

    NumberAnimation {
        id: arrival

        target: picture
        property: "scale"
        from: 0
        to: 1
        duration: 260
        easing.type: Easing.OutBack
    }

    // ---------------- Bounces --------------------------------------------

    property real hop: 0
    property bool opening: false

    function bounce(times: int): void {
        if (!Mac.dockBounces)
            return;
        bounces.loops = times;
        bounces.restart();
    }

    SequentialAnimation {
        id: bounces

        NumberAnimation { target: root; property: "hop"; from: 0; to: root.dock.size * 0.62; duration: 250; easing.type: Easing.OutQuad }
        NumberAnimation { target: root; property: "hop"; to: 0; duration: 250; easing.type: Easing.InQuad }
    }

    // It bounces until its window is there, and gives up after ten seconds: an
    // app that only lives in the tray never opens one.
    Timer {
        interval: 500
        repeat: true
        running: root.opening && !root.modelData.running
        property int beats: 0
        onRunningChanged: {
            beats = 0;
            if (!running)
                root.opening = false;
        }
        onTriggered: {
            beats += 1;
            if (beats >= 20)
                root.opening = false;
            else if (!bounces.running)
                root.bounce(1);
        }
    }

    onBadgeChanged: if (root.badge > 0 && root.placed)
        root.bounce(1)

    function open(): void {
        if (!root.modelData.running) {
            root.opening = true;
            root.bounce(1);
        }
        DockState.activate(root.modelData.id);
    }

    // ---------------- Drawing --------------------------------------------

    AppIcon {
        id: picture

        width: parent.width
        height: parent.height
        y: -root.hop
        transformOrigin: Item.Bottom
        icon: root.modelData.icon

        Rectangle {
            anchors.fill: parent
            radius: width * 0.24
            color: "#000000"
            opacity: pointer.pressed && !root.held ? 0.35 : drop.containsDrag ? 0.2 : 0
        }

        Rectangle {
            x: parent.width - width + 5
            y: -5
            width: Math.max(20, count.implicitWidth + 10)
            height: 20
            radius: 10
            color: Mac.red
            scale: root.badge > 0 ? 1 : 0

            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack } }

            Label {
                id: count

                anchors.centerIn: parent
                text: root.badge
                size: 12
                font.weight: Font.DemiBold
            }
        }
    }

    // The dot of an open app. Outside the icon, so the zoom does not grow it.
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height + 4
        width: 4
        height: 4
        radius: 2
        color: Mac.ink
        opacity: root.modelData.running && !root.held ? 1 : 0

        Behavior on opacity { NumberAnimation { duration: 300 } }
    }

    DropArea {
        id: drop

        anchors.fill: parent
        onDropped: event => {
            if (event.hasUrls)
                DockState.openWith(root.modelData.id, event.urls);
        }
    }

    MouseArea {
        id: pointer

        property point from: Qt.point(0, 0)

        x: (parent.width - width) / 2
        width: root.rightEdge - root.leftEdge
        height: parent.height + 22
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true

        onEntered: root.dock.hovered(root)
        onPressed: mouse => from = mapToItem(null, mouse.x, mouse.y)
        onPositionChanged: mouse => {
            if (!(pressedButtons & Qt.LeftButton))
                return;
            const at = mapToItem(null, mouse.x, mouse.y);
            if (!root.held && Math.hypot(at.x - from.x, at.y - from.y) < 7)
                return;
            root.dock.dragX = at.x;
            root.dock.dragY = at.y;
            root.dock.dragged = root;
            root.dock.hovered(root);
        }
        onReleased: {
            if (!root.held)
                return;
            const out = root.dock.dragOut;
            const order = root.dock.order;
            root.dock.dragged = null;
            if (!root.modelData.pinned)
                return;
            if (out)
                root.dock.remove(root);
            else
                DockState.reorder(order.filter(id => DockState.pinned(id)));
        }
        onCanceled: root.dock.dragged = null
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton)
                root.dock.openMenu(root);
            else if (!root.dock.closeMenu() && Math.hypot(mapToItem(null, mouse.x, mouse.y).x - from.x, 0) < 7)
                root.open();
        }
    }
}
