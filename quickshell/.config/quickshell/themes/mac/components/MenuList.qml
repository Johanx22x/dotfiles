pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.themes.mac

// A menu: rows that light up in the accent, and lines between them. An entry is
// { text, run } and an empty one is a line.
Column {
    id: root

    property var entries: []
    property int minWidth: 220
    signal chosen

    padding: 5

    readonly property int rowWidth: {
        let widest = root.minWidth - 10;
        for (const row of rows.children)
            widest = Math.max(widest, row.wanted ?? 0);
        return widest;
    }

    Column {
        id: rows

        Repeater {
            model: root.entries

            Item {
                id: row

                required property var modelData
                readonly property bool line: !row.modelData.text
                readonly property real wanted: label.implicitWidth + 22

                width: root.rowWidth
                height: row.line ? 11 : Math.max(31, label.implicitHeight + 12)

                Rectangle {
                    anchors.verticalCenter: parent.verticalCenter
                    x: 8
                    width: parent.width - 16
                    height: 1
                    visible: row.line
                    color: Mac.line
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 7
                    visible: !row.line && pointer.containsMouse
                    color: Theme.primary
                }

                Label {
                    id: label

                    x: 11
                    height: parent.height
                    width: parent.width - 22
                    text: row.modelData.text ?? ""
                    color: pointer.containsMouse ? Theme.textOnPrimary : Mac.ink
                }

                MouseArea {
                    id: pointer

                    anchors.fill: parent
                    enabled: !row.line
                    hoverEnabled: true
                    onClicked: {
                        root.chosen();
                        row.modelData.run();
                    }
                }
            }
        }
    }
}
