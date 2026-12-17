// One entry of a menu.

import QtQuick
import qs
import qs.themes.windows

Item {
    id: root

    property string label: ""
    property string glyph: ""
    property string iconSource: ""

    // It opens another menu.
    property bool trailing: false
    property bool checked: false

    signal activated

    readonly property bool leading: root.checked
        || root.glyph !== ""
        || root.iconSource !== ""

    implicitHeight: Fluent.menuItemHeight

    // ADDED UP OUT OF WHAT IS ACTUALLY DRAWN, and the chevron is why. It was
    // budgeted at the icon column's 16 first, and Segoe's chevron measures
    // wider than that with its bearings, so every item with a submenu came out
    // four pixels short and elided its own label -- "Open wi..." in the
    // photograph. A width that guesses at a glyph is a width that is wrong for
    // one font.
    implicitWidth: 2 * Fluent.menuItemInset + 2 * Fluent.controlPaddingH
        + (root.leading ? lead.width + 8 : 0)
        + word.implicitWidth
        + (root.trailing ? chevron.implicitWidth : 0)

    Rectangle {
        id: plate

        anchors.fill: parent
        anchors.leftMargin: Fluent.menuItemInset
        anchors.rightMargin: Fluent.menuItemInset

        radius: Fluent.controlRadius
        opacity: root.enabled ? 1 : Fluent.disabledOpacity

        color: {
            if (pointer.pressed)
                return Fluent.fillPress;
            if (pointer.containsMouse)
                return Fluent.fillSubtleHover;
            return "transparent";
        }

        Item {
            id: lead

            anchors.left: parent.left
            anchors.leftMargin: Fluent.controlPaddingH
            anchors.verticalCenter: parent.verticalCenter

            width: root.leading ? Fluent.navIcon : 0
            height: Fluent.navIcon

            Image {
                anchors.fill: parent

                source: root.iconSource
                visible: !root.checked && root.iconSource !== "" && status === Image.Ready
                sourceSize.width: width
                sourceSize.height: height
                fillMode: Image.PreserveAspectFit
                asynchronous: true
            }

            Text {
                anchors.centerIn: parent

                visible: root.checked || (root.glyph !== "" && root.iconSource === "")
                text: root.checked ? Icons.check : root.glyph
                font.family: Theme.fontFamily
                font.pointSize: Fluent.glyphSmallSize
                color: Theme.textOnSurface
            }
        }

        Text {
            id: word

            anchors.left: lead.right
            anchors.leftMargin: root.leading ? 8 : 0
            anchors.right: chevron.left
            anchors.verticalCenter: parent.verticalCenter

            text: root.label
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Fluent.bodySize
            color: Theme.textOnSurface
        }

        Text {
            id: chevron

            anchors.right: parent.right
            anchors.rightMargin: Fluent.controlPaddingH
            anchors.verticalCenter: parent.verticalCenter

            width: root.trailing ? implicitWidth : 0
            visible: root.trailing
            text: Icons.chevronRight
            font.family: Theme.fontFamily
            font.pointSize: Fluent.glyphSmallSize
            color: Theme.textOnSurfaceVariant
        }

        MouseArea {
            id: pointer

            anchors.fill: parent
            hoverEnabled: true

            enabled: root.enabled

            onClicked: root.activated()
        }
    }
}
