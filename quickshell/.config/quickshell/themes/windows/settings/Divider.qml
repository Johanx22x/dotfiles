// A break. Between cards it is air, because Windows has no rules between them, and
// inside an expander it is the line that separates its rows.

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows

Drawing {
    id: root

    required property Model.Divider row

    implicitHeight: root.nested ? 2 * Fluent.textLeading + 1 : Fluent.cardStackGap

    Rectangle {
        y: Fluent.textLeading
        width: parent.width
        height: 1
        visible: root.nested
        color: Theme.outlineVariant
    }
}
