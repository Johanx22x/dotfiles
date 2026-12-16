import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model

Item {
    id: root

    required property Model.LogView row

    implicitHeight: root.row.text === "" ? 0 : Math.min(text.implicitHeight + 12, 220)

    ScrollList {
        id: view

        x: Theme.groupPadding
        width: root.width - Theme.groupPadding * 2
        height: root.height
        contentHeight: text.implicitHeight + 12

        // The end is the part that is happening.
        // Whichever of the two settles last is the one that knows where the end is.
        onContentHeightChanged: view.toEnd()
        onHeightChanged: view.toEnd()

        function toEnd(): void {
            view.contentY = Math.max(0, view.contentHeight - view.height);
        }

        Text {
            id: text

            y: 6
            width: parent.width
            text: root.row.text
            wrapMode: Text.WrapAnywhere
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 2
            color: Theme.textOnSurfaceVariant
        }
    }
}
