// A change that undoes itself unless somebody says to keep it.

import QtQuick
import qs.modules.settings.model as Model
import qs.themes.mac

Line {
    id: root

    required property Model.PendingRow row

    label: root.row.question
    hint: `Reverting in ${root.row.seconds} s`
    hintInk: Mac.amber

    behind: Rectangle {
        anchors.fill: parent
        anchors.margins: 4
        radius: 9
        color: Qt.alpha(Mac.amber, 0.12)
    }

    Push {
        entry: ({ id: "", text: "Revert" })
        onPressed: root.row.reverted()
    }

    Push {
        entry: ({ id: "", text: "Keep", filled: true })
        onPressed: root.row.kept()
    }
}
