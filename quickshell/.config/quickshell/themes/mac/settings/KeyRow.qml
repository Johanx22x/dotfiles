// A key chosen by pressing it. It has the keyboard while it waits for one.

import QtQuick
import qs.modules.settings.model as Model

Line {
    id: root

    required property Model.KeyRow row

    label: root.row.label

    function ask(): void {
        if (root.row.capturing) {
            root.row.cancel();
        } else {
            root.row.start();
            root.forceActiveFocus();
        }
    }

    // Waiting for a key that can no longer arrive would leave it stuck.
    onActiveFocusChanged: if (!root.activeFocus) root.row?.cancel()
    onVisibleChanged: if (!root.visible) root.row?.cancel()

    Keys.onPressed: event => {
        if (!root.row.capturing)
            return;
        root.row.press(event.key, event.isAutoRepeat);
        event.accepted = true;
    }

    Push {
        entry: ({ id: "", text: root.row.prompt || "None", filled: root.row.capturing })
        onPressed: root.ask()
    }
}
