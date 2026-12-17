// One search result: the row, and the section and page it lives in.

import QtQuick
import qs

Rectangle {
    id: root

    required property var row

    signal clicked

    implicitHeight: Theme.groupHeight + 8

    radius: Theme.cardRadius

    color: resultMouse.containsMouse ? Theme.surfaceContainerHigh : Theme.surfaceContainer

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    Text {
        id: resultGlyph

        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter

        text: root.row.glyph
        visible: text !== ""
        font.family: Theme.fontFamily
        font.pointSize: Theme.iconSize
        color: Theme.textOnSurfaceVariant
    }

    Column {
        anchors.left: resultGlyph.visible ? resultGlyph.right : parent.left
        anchors.leftMargin: resultGlyph.visible ? Theme.itemSpacing : Theme.groupPadding
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1

        Text {
            width: parent.width
            text: root.row.label
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: Theme.textOnSurface
        }

        // The trail, so a row with a generic name is placed: "Default timeout"
        // alone could be three things.
        Text {
            width: parent.width
            text: root.row.section !== "" && root.row.section !== root.row.pageTitle
                ? `${root.row.pageTitle} › ${root.row.section}`
                : root.row.pageTitle
            elide: Text.ElideRight
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize - 3
            color: Theme.textOnSurfaceVariant
        }
    }

    MouseArea {
        id: resultMouse

        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
