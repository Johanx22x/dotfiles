import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model

Column {
    id: root

    required property Model.Group row

    spacing: 2

    Rectangle {
        width: root.width
        height: 34
        visible: root.row.label !== "" || root.row.collapsible
        radius: Theme.groupRadius
        color: mouse.containsMouse || (root.row.collapsible && root.row.expanded)
            ? Theme.surfaceContainerHigh : "transparent"

        Behavior on color {
            ColorAnimation { duration: Theme.animDuration }
        }

        Text {
            id: glyph

            anchors.left: parent.left
            anchors.leftMargin: Theme.groupPadding
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.glyph !== "" ? root.row.glyph
                : !root.row.collapsible ? ""
                : root.row.expanded ? Icons.chevronDown : Icons.chevronRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: Theme.textOnSurfaceVariant
        }

        Text {
            anchors.left: glyph.right
            anchors.leftMargin: Theme.itemSpacing
            anchors.right: detail.left
            anchors.rightMargin: Theme.itemSpacing
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.label
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: Theme.textOnSurface
        }

        Text {
            id: detail

            anchors.right: parent.right
            anchors.rightMargin: Theme.groupPadding
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.detail
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 1
            color: root.row.collapsible && root.row.expanded
                ? Theme.primary : Theme.textOnSurfaceVariant
        }

        MouseArea {
            id: mouse

            anchors.fill: parent
            enabled: root.row.collapsible
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.row.toggle()
        }
    }

    ScrollList {
        width: root.width
        visible: root.row.expanded && list.implicitHeight > 0
        height: root.row.long ? Math.min(list.implicitHeight, 220) : list.implicitHeight
        contentHeight: list.implicitHeight
        // Nothing is cut off a list that shows all of itself, tooltips included.
        clip: root.row.long

        ItemList {
            id: list

            width: parent.width
            spacing: 2
            items: root.row.expanded ? root.row.items : []
        }
    }
}
