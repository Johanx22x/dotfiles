// Something to read, and nothing to press.

import qs.modules.settings.model as Model

Line {
    id: root

    required property Model.InfoRow row

    label: root.row.label
    hint: root.row.description
}
