// A card whose answer is one of a few.
//
// A SelectorBar and not a ComboBox, which is what Windows would mostly use: that
// one is a popup, and here there is no window for it to open in. The chosen
// segment is a step lighter and has the accent bar of the navigation pane lying
// under it. Segments that do not fit in one line take another.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.settings.model as Model
import qs.themes.windows

Card {
    id: root

    required property Model.ChoiceRow row

    readonly property var segments: root.row.options.map(option => {
        const text = root.row.labelOf(option);
        return {
            text: text,
            value: root.row.valueOf(option),
            width: Math.max(Fluent.controlHeight,
                Math.ceil(metrics.advanceWidth(text)) + 2 * Fluent.controlPaddingH)
        };
    })

    glyph: root.row.glyph
    label: root.row.label
    detail: root.row.hint
    lights: true
    wants: root.segments.reduce((sum, segment) => sum + segment.width, 2)

    FontMetrics {
        id: metrics

        font.family: Theme.fontFamily
        font.pointSize: Fluent.bodySize
    }

    Rectangle {
        width: Math.min(root.wants, root.room)
        height: cells.implicitHeight + 2
        radius: Fluent.controlRadius
        color: "transparent"
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, Fluent.elevationRest)

        Flow {
            id: cells

            x: 1
            y: 1
            width: parent.width - 2

            Repeater {
                model: root.segments

                Rectangle {
                    id: cell

                    required property var modelData

                    readonly property bool current: cell.modelData.value === root.row.value

                    width: Math.min(cell.modelData.width, cells.width)
                    height: Fluent.controlHeight
                    radius: Fluent.controlRadius - 1
                    color: touch.pressed ? Fluent.fillPress
                        : cell.current ? Theme.surfaceContainerHighest
                        : touch.containsMouse ? Fluent.fillSubtleHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        width: Math.min(implicitWidth, parent.width - Fluent.controlPaddingH)
                        text: cell.modelData.text
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pointSize: Fluent.bodySize
                        color: cell.current ? Theme.textOnSurface : Theme.textOnSurfaceVariant
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 2
                        width: Fluent.indicatorHeight
                        height: Fluent.indicatorWidth
                        radius: Fluent.indicatorRadius
                        visible: cell.current
                        color: Theme.primary
                    }

                    MouseArea {
                        id: touch

                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: root.row.chosen(cell.modelData.value)
                    }
                }
            }
        }
    }
}
