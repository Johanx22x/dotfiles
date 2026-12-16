// One of a few, as a segmented strip with every option on show.

pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.components
import qs.modules.settings.model as Model

Rectangle {
    id: root

    required property Model.ChoiceRow row

    // WHAT THE FACADE READS BACK. The label line plus the segment track less
    // their overlap, which is a number about this theme's two-storey layout and
    // nothing the host could reconstruct. It is what the row was before the
    // split, term for term.
    implicitHeight: Theme.groupHeight + segments.height - 4

    radius: Theme.groupRadius
    color: mouse.containsMouse ? Theme.surfaceContainerHigh : "transparent"

    Behavior on color {
        ColorAnimation { duration: Theme.animDuration }
    }

    opacity: root.enabled ? 1 : 0.4

    MouseArea {
        id: mouse

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.NoButton
    }

    Row {
        id: labelRow

        anchors.top: parent.top
        anchors.topMargin: 8
        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        spacing: Theme.itemSpacing

        Text {
            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.glyph !== ""
            text: root.row.glyph
            font.family: Theme.fontFamily
            font.pointSize: Theme.iconSize
            color: Theme.textOnSurfaceVariant

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }

        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: root.row.label
            font.family: Theme.fontFamily
            font.pointSize: Theme.fontSize
            font.weight: Theme.fontWeight
            color: Theme.textOnSurface

            Behavior on color {
                ColorAnimation { duration: Theme.recolorDuration }
            }
        }

        Item {
            id: hintMark

            anchors.verticalCenter: parent.verticalCenter
            visible: root.row.hint !== ""
            implicitWidth: Theme.groupHeight - 12
            implicitHeight: Theme.groupHeight - 12

            Text {
                anchors.centerIn: parent
                text: Icons.info
                font.family: Theme.fontFamily
                font.pointSize: Theme.iconSize
                color: hintMouse.containsMouse ? Theme.primary : Theme.outline

                Behavior on color {
                    ColorAnimation { duration: Theme.animDuration }
                }
            }

            MouseArea {
                id: hintMouse

                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.NoButton
            }
        }
    }

    // THE BAND IS THE LABEL LINE AND NOT THE WHOLE ROW, which is what makes
    // this row different from the others. A ChoiceRow is two storeys: the
    // label with its mark on top, the segment track underneath. A note
    // measured off the whole row would open below the segments, a long way
    // from the mark that asked for it and with a control in between; measured
    // off the label line it opens right under the words it is explaining, and
    // covers the segments, which is fine -- they are still there when it
    // fades.
    //
    // Which is also why the band matters rather than just a y: when there is
    // no room below, Tooltip flips it above the LABEL LINE, not above the
    // segments, so the note stays attached to the same end of the row either
    // way.
    //
    // Tooltip is still the host's component and not a themed one -- it has not
    // been split, and until it is, this instantiates components/Tooltip.qml.
    // The extra Loader between this item and the row changes nothing it
    // depends on: Tooltip sums `y` up the parent chain to whatever ancestor
    // clips, and both of the items the split inserted sit at y=0.
    Tooltip {
        text: root.row.hint
        shown: hintMouse.containsMouse

        x: Theme.groupPadding
        anchorY: labelRow.y
        anchorHeight: labelRow.height
        gap: 2
        z: 200
    }

    // The track behind the segments, so the unchosen ones read as part of one
    // control rather than as three loose buttons.
    Rectangle {
        id: segments

        anchors.top: labelRow.bottom
        anchors.topMargin: 6
        anchors.left: parent.left
        anchors.leftMargin: Theme.groupPadding
        anchors.right: parent.right
        anchors.rightMargin: Theme.groupPadding

        height: Theme.groupHeight - 8
        radius: height / 2
        color: Qt.alpha(Theme.surfaceContainerHighest, 0.5)

        Behavior on color {
            ColorAnimation { duration: Theme.recolorDuration }
        }

        Row {
            anchors.fill: parent
            anchors.margins: 3

            Repeater {
                model: root.row.options

                Rectangle {
                    id: segment

                    required property var modelData
                    required property int index

                    readonly property bool current: root.row.valueOf(modelData) === root.row.value

                    // Equal shares of the track, minus nothing: the segments
                    // touch, which is what makes them one control. A gap here
                    // and it is a row of pills again.
                    width: segments.width / Math.max(1, root.row.options.length) - 6 / Math.max(1, root.row.options.length)
                    height: parent.height
                    radius: height / 2

                    color: segment.current ? Theme.primary
                        : segmentMouse.containsMouse ? Theme.surfaceContainerHigh
                        : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Theme.animDuration }
                    }

                    Text {
                        anchors.centerIn: parent
                        width: parent.width - 8
                        horizontalAlignment: Text.AlignHCenter
                        elide: Text.ElideRight
                        text: root.row.labelOf(segment.modelData)
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize - 1
                        font.weight: segment.current ? Font.Bold : Theme.fontWeight
                        color: segment.current ? Theme.textOnPrimary : Theme.textOnSurfaceVariant

                        Behavior on color {
                            ColorAnimation { duration: Theme.animDuration }
                        }
                    }

                    MouseArea {
                        id: segmentMouse

                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        enabled: root.enabled
                        onClicked: root.row.chosen(root.row.valueOf(segment.modelData))
                    }
                }
            }
        }
    }
}
