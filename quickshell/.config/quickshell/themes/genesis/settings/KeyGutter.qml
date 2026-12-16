// How wide the column of keycaps is, so that every description beside one starts
// at the same x.
//
// ADDED UP FROM EVERY CHORD THERE IS and not from the rows on screen: a filter
// would slide the whole list sideways as it is typed. A chord wider than this
// hangs off the left edge of the card.

pragma Singleton

import Quickshell
import QtQuick
import qs
import qs.modules.cheatsheet

Singleton {
    id: root

    // Between one cap and the next.
    readonly property int spacing: 5

    // Handed to each Chip, so that what is measured is what is drawn.
    readonly property int padding: 14
    readonly property font font: ruler.font

    readonly property int width: {
        // advanceWidth() is a call, so the font has to be read here for a change
        // of type size to be noticed. Unresolved, it measures as nothing.
        if (ruler.font.family === "" || ruler.font.pointSize <= 0)
            return 150;

        let widest = 150;
        for (const entry of Keybinds.entries) {
            let chord = root.spacing * (entry.keys.length - 1);
            for (const key of entry.keys)
                chord += ruler.advanceWidth(key) + root.padding;
            widest = Math.max(widest, chord);
        }
        return Math.ceil(widest);
    }

    FontMetrics {
        id: ruler

        font.family: Theme.fontFamily
        font.pointSize: Theme.fontSize - 1.5
        font.weight: Theme.fontWeight
    }
}
