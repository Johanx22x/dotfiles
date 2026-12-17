// Items kept together inside a group. It may have a heading, which opens and closes it
// when the group can be put away, and a long one scrolls by itself.

import QtQuick
import qs.components as Core
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Drawing {
    id: root

    required property Model.Group row

    readonly property bool headed: root.row.label !== "" || root.row.collapsible
    readonly property bool folds: root.row.collapsible

    // Only a heading has an edge of its own: without one the first row draws it.
    lined: root.headed
    opacity: 1

    implicitHeight: heading.height + view.height

    Item {
        id: heading

        width: parent.width
        height: root.headed ? Math.max(root.folds ? 46 : 38, name.implicitHeight + 20) : 0
        visible: root.headed
        opacity: root.enabled ? 1 : 0.45

        Rectangle {
            anchors.fill: parent
            anchors.margins: 4
            radius: 8
            visible: press.containsMouse
            color: Mac.film
        }

        MouseArea {
            id: press
            anchors.fill: parent
            enabled: root.folds
            hoverEnabled: true
            onClicked: root.row.toggle()
        }

        Label {
            id: name
            x: root.lead
            width: detail.x - x - 16
            height: parent.height
            text: root.row.label
            size: root.folds ? 14 : 13
            font.weight: root.folds ? Font.Medium : Font.DemiBold
            color: root.folds ? Mac.ink : Mac.dim
        }

        Label {
            id: detail
            x: parent.width - width - root.pad - (root.folds ? 24 : 0)
            width: Math.min(implicitWidth, parent.width / 2)
            height: parent.height
            text: root.row.detail
            size: 13
            font.weight: Font.Normal
            color: Mac.dim
        }

        Symbol {
            anchors.verticalCenter: parent.verticalCenter
            x: parent.width - width - root.pad
            visible: root.folds
            name: "forward"
            size: 16
            color: Mac.dim
            rotation: root.row.expanded ? 90 : 0

            Behavior on rotation { NumberAnimation { duration: 160 } }
        }
    }

    Core.ScrollList {
        id: view

        y: heading.height
        width: parent.width
        height: root.row.long ? Math.min(list.implicitHeight, 360) : list.implicitHeight
        visible: height > 0
        contentHeight: list.implicitHeight

        ItemList {
            id: list
            width: parent.width
            indent: root.indent + (root.folds ? 12 : 0)
            above: root.folds ? "group" : root.headed ? "" : root.before
            items: root.row.expanded ? root.row.items : []
        }
    }
}
