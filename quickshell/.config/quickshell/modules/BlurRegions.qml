pragma Singleton

// Which parts of each window the compositor should blur behind, gathered from
// the panes that ask. Draws nothing: a theme's pane registers its Region with
// the window it sits in, and the window -- a theme's or one of the core's,
// such as the popouts -- hands the compositor the union through
// BackgroundEffect.blurRegion:
//
//     BackgroundEffect.blurRegion: Region { regions: BlurRegions.of(win, BlurRegions.revision) }
//
// WHY A REGISTRY. BackgroundEffect attaches to a WINDOW and takes one region,
// while the panes that want blur live anywhere inside it: the desktop holds
// every widget in one surface, and the core's popout window holds whatever a
// theme hangs under its bar. A window that nothing registered with asks for
// an empty region, which is no blur at all -- what every theme but one gets.
//
// `revision` is passed in only so the binding above re-reads when a pane
// comes or goes; the list itself is not a notifying property.

import Quickshell
import QtQuick

Singleton {
    id: root

    property int revision: 0
    property var entries: []

    function add(window: QtObject, region: QtObject): void {
        if (!window || !region || root.entries.some(entry => entry.region === region))
            return;
        root.entries = root.entries.concat([{ window: window, region: region }]);
        root.revision++;
    }

    function remove(region: QtObject): void {
        const kept = root.entries.filter(entry => entry.region !== region);
        if (kept.length === root.entries.length)
            return;
        root.entries = kept;
        root.revision++;
    }

    function of(window: QtObject, revision: int): var {
        return root.entries.filter(entry => entry.window === window).map(entry => entry.region);
    }
}
