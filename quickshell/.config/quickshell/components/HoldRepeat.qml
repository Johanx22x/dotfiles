// A button that repeats while it is held down: once at the press, and then again and
// again after a pause. It draws nothing -- a theme calls press() and release() from
// whatever it made the button out of.
//
//     HoldRepeat {
//         id: hold
//         active: root.enabled
//         onTriggered: root.step()
//     }
//
//     MouseArea {
//         onPressed: hold.press()
//         onReleased: hold.release()
//         onCanceled: hold.release()
//     }
//
// The pause is what keeps an ordinary click from counting twice, and the pace after it
// is about as fast as somebody can watch a number and still let go on the right one.

import Quickshell
import QtQuick

Scope {
    id: root

    // False stops a repeat that is under way. A button that reaches its limit while it
    // is held is disabled, and gets no release to stop it.
    property bool active: true

    signal triggered

    function press(): void {
        root.triggered();
        delay.restart();
    }

    function release(): void {
        delay.stop();
        again.stop();
    }

    onActiveChanged: {
        if (!root.active)
            root.release();
    }

    Timer {
        id: delay

        interval: 400
        onTriggered: again.start()
    }

    Timer {
        id: again

        interval: 60
        repeat: true
        onTriggered: root.triggered()
    }
}
