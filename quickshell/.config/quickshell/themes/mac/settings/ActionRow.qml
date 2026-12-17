// A sentence with its button, or a whole row to press when the button has no name.

import QtQuick
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Line {
    id: root

    required property Model.ActionRow row

    readonly property bool named: root.row.actionText !== ""

    label: root.row.label
    hint: root.row.description

    behind: MouseArea {
        anchors.fill: parent
        enabled: !root.named && root.row.actionEnabled
        onClicked: root.row.triggered()
    }

    Push {
        visible: root.named
        entry: ({ id: "", text: root.row.actionText, enabled: root.row.actionEnabled })
        onPressed: root.row.triggered()
    }

    Symbol {
        visible: !root.named
        name: "forward"
        size: 16
        color: Mac.dim
    }
}
