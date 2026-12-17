// On or off. The whole row answers, and the switch only shows the state.

import QtQuick
import qs.modules.settings.model as Model
import "../components"

Line {
    id: root

    required property Model.ToggleRow row

    label: root.row.label
    hint: root.row.description

    behind: MouseArea {
        anchors.fill: parent
        onClicked: root.row.toggled(!root.row.checked)
    }

    Switch {
        checked: root.row.checked
    }
}
