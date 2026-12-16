// A card that waits for a key. The button says which one it is and turns to the
// accent while it listens.

import QtQuick
import qs.modules.settings.model as Model

Card {
    id: root

    required property Model.KeyRow row

    glyph: root.row.glyph
    label: root.row.label
    pressable: true
    onActivated: root.listen()

    function listen(): void {
        if (root.row.capturing) {
            root.row.cancel();
            return;
        }
        root.row.start();
        root.forceActiveFocus();
    }

    // Looking away is an answer too.
    onActiveFocusChanged: {
        if (!root.activeFocus)
            root.row?.cancel();
    }
    onVisibleChanged: {
        if (!root.visible)
            root.row?.cancel();
    }

    Keys.onPressed: event => {
        if (root.row.capturing) {
            root.row.press(event.key, event.isAutoRepeat);
            event.accepted = true;
        }
    }

    Button {
        entry: ({ id: "key", text: root.row.prompt, filled: root.row.capturing })
        onPressed: root.listen()
    }
}
