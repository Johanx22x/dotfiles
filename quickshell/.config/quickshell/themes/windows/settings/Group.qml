// A SettingsExpander: one card whose first row is a setting of its own and whose
// others are 52 tall, with a line between them. Without a name it is only the card,
// which is how a list too long to have one for each of its rows is kept together.

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model
import qs.themes.windows

Drawing {
    id: root

    required property Model.Group row

    readonly property bool headed: root.row.label !== "" || root.row.collapsible
    readonly property bool open: root.row.expanded && list.implicitHeight > 0
    readonly property real inset: root.nested ? 0 : Fluent.cardGapInset

    implicitHeight: header.height + (root.open ? view.height + 2 * Fluent.textLeading : 0) + 2 * root.inset

    Plate {
        anchors.fill: parent
        anchors.topMargin: root.inset
        anchors.bottomMargin: root.inset
        housed: !root.nested
        opacity: root.enabled ? 1 : Fluent.disabledOpacity

        Plate {
            id: header

            width: parent.width
            height: !root.headed ? 0 : root.nested ? Fluent.expanderChildHeight : Fluent.cardMinHeight
            visible: root.headed
            housed: false
            hovered: root.row.collapsible && press.containsMouse
            pressed: press.pressed

            MouseArea {
                id: press

                anchors.fill: parent
                enabled: root.row.collapsible
                hoverEnabled: true
                onClicked: root.row.toggle()
            }

            Text {
                x: Fluent.cardPadding
                anchors.verticalCenter: parent.verticalCenter
                width: Fluent.cardIconMax
                horizontalAlignment: Text.AlignHCenter
                text: root.row.glyph
                font.family: Theme.fontFamily
                font.pointSize: Fluent.glyphSize
                color: Theme.textOnSurface
            }

            Text {
                anchors.left: parent.left
                anchors.leftMargin: Math.max(root.nested ? root.indent : Fluent.cardPadding,
                    root.row.glyph !== "" ? Fluent.cardPadding + Fluent.cardIconMax + Fluent.cardIconGap : 0)
                anchors.right: detail.left
                anchors.rightMargin: Fluent.cardActionGutter
                anchors.verticalCenter: parent.verticalCenter
                text: root.row.label
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Fluent.bodySize
                color: Theme.textOnSurface
            }

            Text {
                id: detail

                anchors.right: chevron.left
                anchors.rightMargin: chevron.visible ? Fluent.cardPadding : 0
                anchors.verticalCenter: parent.verticalCenter
                width: Math.min(implicitWidth, parent.width / 2)
                text: root.row.detail
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pointSize: Fluent.bodySize
                color: Theme.textOnSurfaceVariant
            }

            Text {
                id: chevron

                anchors.right: parent.right
                anchors.rightMargin: Fluent.cardPadding
                anchors.verticalCenter: parent.verticalCenter
                width: root.row.collapsible ? Fluent.navIcon : 0
                horizontalAlignment: Text.AlignHCenter
                visible: root.row.collapsible
                text: Icons.chevronDown
                rotation: root.row.expanded ? 180 : 0
                font.family: Theme.fontFamily
                font.pointSize: Fluent.captionSize
                color: Theme.textOnSurface

                Behavior on rotation {
                    NumberAnimation { duration: Fluent.fastMs }
                }
            }
        }

        Rectangle {
            y: header.height
            width: parent.width
            height: 1
            visible: root.open && root.headed
            color: Qt.rgba(0, 0, 0, Fluent.cardStrokeAlpha)
        }

        ScrollList {
            id: view

            y: header.height + Fluent.textLeading
            width: parent.width
            height: root.row.long ? Math.min(list.implicitHeight, Fluent.longListHeight) : list.implicitHeight
            visible: root.open
            contentHeight: list.implicitHeight

            ItemList {
                id: list

                width: parent.width
                nested: true
                indent: root.headed ? Fluent.expanderChildIndent : Fluent.cardPadding
                items: root.row.expanded ? root.row.items : []
            }
        }
    }
}
