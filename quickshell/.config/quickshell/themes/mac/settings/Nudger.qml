// A value between two small buttons that repeat while they are held.

import QtQuick
import qs.components as Core
import qs.themes.mac
import "../components"

Row {
    id: root

    property string reading: ""
    property bool canLower: true
    property bool canRaise: true
    property string lowerSymbol: "minus"
    property string raiseSymbol: "plus"

    signal stepped(int direction)

    // The widest value so far, so that a button does not slide away from under the pointer.
    property real widest: 52

    spacing: 6

    Nub {
        symbol: root.lowerSymbol
        enabled: root.canLower
        onFired: root.stepped(-1)
    }

    Label {
        width: root.widest
        height: 26
        horizontalAlignment: Text.AlignHCenter
        text: root.reading
        size: 13.5

        onImplicitWidthChanged: root.widest = Math.max(root.widest, Math.ceil(implicitWidth))
    }

    Nub {
        symbol: root.raiseSymbol
        enabled: root.canRaise
        onFired: root.stepped(1)
    }

    component Nub: Rectangle {
        id: nub

        property alias symbol: mark.name

        signal fired

        width: 26
        height: 26
        radius: 7
        color: press.pressed ? Mac.film3 : press.containsMouse ? Mac.film2 : Mac.film
        opacity: nub.enabled ? 1 : 0.35

        Core.HoldRepeat {
            id: hold
            active: nub.enabled
            onTriggered: nub.fired()
        }

        Symbol {
            id: mark
            anchors.centerIn: parent
            size: 14
            weight: 2.4
        }

        MouseArea {
            id: press
            anchors.fill: parent
            hoverEnabled: true
            onPressed: hold.press()
            onReleased: hold.release()
            onCanceled: hold.release()
        }
    }
}
