// A change waiting to be confirmed, as an InfoBar.
//
// There is no timer in here: the seconds are the model's, and go on counting when
// nobody is looking at this page.

import QtQuick
import qs
import qs.modules.settings.model as Model

Card {
    id: root

    required property Model.PendingRow row

    glyph: Icons.timerSand
    label: root.row.question
    detail: `Reverting in ${root.row.seconds}s`
    detailInk: Theme.textOnSurface
    tint: Theme.warning

    Button {
        entry: ({ id: "keep", text: "Keep", glyph: Icons.contentSave, filled: true })
        onPressed: root.row.kept()
    }

    Button {
        entry: ({ id: "revert", text: "Revert now" })
        onPressed: root.row.reverted()
    }
}
