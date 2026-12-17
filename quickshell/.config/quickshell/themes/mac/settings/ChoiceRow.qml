// One of a few. A segmented control while every answer fits in one line, and a
// wrapped set of pills when they do not.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.mac
import "../components"

Line {
    id: root

    required property Model.ChoiceRow row

    readonly property int cellHeight: Math.max(26, Mac.px(13) + 11)
    readonly property var cells: {
        // Read so that the widths are taken again when the font changes: a call says nothing.
        void metrics.font;
        return root.row.options.map(option => {
            const text = root.row.labelOf(option);
            return {
                text: text,
                value: root.row.valueOf(option),
                width: Math.ceil(metrics.advanceWidth(text)) + 26
            };
        });
    }
    readonly property real natural: root.cells.reduce((sum, cell) => sum + cell.width, 6)
    readonly property bool segmented: root.natural <= root.room

    label: root.row.label
    hint: root.row.hint
    wants: root.segmented ? root.natural : root.room

    FontMetrics {
        id: metrics
        font.family: Theme.fontFamily
        font.pixelSize: Mac.px(13)
        font.weight: Font.Medium
    }

    Rectangle {
        width: root.wants
        height: flow.implicitHeight + (root.segmented ? 6 : 0)
        radius: 9
        color: root.segmented ? Qt.rgba(0, 0, 0, 0.19) : "transparent"

        Flow {
            id: flow

            anchors.centerIn: parent
            width: parent.width - (root.segmented ? 6 : 0)
            spacing: root.segmented ? 0 : 6

            Repeater {
                model: root.cells

                Rectangle {
                    id: cell

                    required property var modelData
                    readonly property bool current: cell.modelData.value === root.row.value

                    width: Math.min(cell.modelData.width, flow.width)
                    height: root.cellHeight
                    radius: 7
                    color: cell.current ? Theme.primary
                        : press.containsMouse ? Mac.film2
                        : root.segmented ? "transparent" : Mac.film

                    Label {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - 12)
                        text: cell.modelData.text
                        size: 13
                        color: cell.current ? Theme.textOnPrimary : Mac.ink
                    }

                    MouseArea {
                        id: press
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.row.chosen(cell.modelData.value)
                    }
                }
            }
        }
    }
}
