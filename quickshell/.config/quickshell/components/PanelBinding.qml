// One panel of a theme, tied to the popout of one bar. Draws nothing.
//
//     PanelBinding {
//         panel: "dashboard"          // the action's name in manifest.json
//         popout: barPopout
//         content: dashboardComponent
//         anchorX: () => island.x + island.width / 2
//     }
//
// Having one of these is also what tells the core that the panel can be opened.

import Quickshell
import QtQuick
import qs.modules

Scope {
    id: root

    required property string panel
    required property var popout
    required property Component content

    // Screen x the panel hangs from. A function, because it is only worth asking at
    // the moment of opening: a widget that is switched off has no position.
    required property var anchorX

    // `modelData` and not `screen`: a window announces its screen again when it
    // becomes visible, which is in the middle of the openAt() below.
    readonly property bool shown: Panels.isOn(root.panel, root.popout?.modelData?.name ?? "")

    function sync(): void {
        if (!root.content || !root.popout)
            return;

        if (root.shown)
            root.popout.openAt(root.anchorX(), root.content);
        else if (root.popout.contentComponent === root.content)
            root.popout.close();
    }

    onShownChanged: root.sync()

    // A bar built while its panel is already open, such as a monitor plugged back
    // in, draws it without waiting for anything to change.
    Component.onCompleted: {
        Panels.offer(root.panel, 1);
        root.sync();
    }

    Component.onDestruction: Panels.offer(root.panel, -1)

    // THE OTHER DIRECTION. The popout can stop showing the panel without anybody
    // telling Panels: a click outside, or a tray menu taking the window over. Only
    // the bar that HAS the panel may clear it. On a move the screen changes first,
    // so the bar losing the panel is already not the one showing it, which is what
    // tells a move apart from a dismissal.
    Connections {
        target: root.popout

        function onContentComponentChanged(): void {
            if (root.shown && root.popout.contentComponent !== root.content)
                Panels.close();
        }
    }
}
