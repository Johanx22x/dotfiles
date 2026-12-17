// What a shortcut does, and its keys.

import qs.modules.settings.model as Model
import qs.themes.mac

Line {
    id: root

    required property Model.BindRow row

    label: root.row.label
    hint: root.row.note
    labelInk: root.ink(root.row.tone, Mac.ink)
    least: 38

    KeyCaps {
        keys: root.row.keys
    }
}
