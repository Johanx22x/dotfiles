// The batteries of whatever is connected: one reading each on the bar, and a panel
// with the details. What they are is modules/bar/Batteries.qml's business.
//
// IT IS ONLY THERE WHEN THERE IS SOMETHING TO SAY. No peripheral, no glyph --
// a permanent empty slot on the bar is worse than the reading being absent,
// because the eye learns to skip the place where it lives.

import QtQuick
import qs
import qs.modules.bar

Row {
    id: root

    // The bar's shared popout, handed down by Bar.qml exactly as the tray
    // gets it. One popout for the whole bar rather than one per widget: it is
    // a single surface that moves and re-fills, so two can never be open at
    // once and the animation is the same wherever it appears.
    required property var popout

    // ---------------- Drawing ----------------

    function tintFor(level: string): color {
        switch (level) {
        case "charging": return Theme.primary;
        case "critical": return Theme.critical;
        case "low":      return Theme.warning;
        default:         return Theme.textOnSurface;
        }
    }

    // One entry that is flat already reads as red text. The pill behind it is for
    // telling which of several it is.
    readonly property bool alertingAlone: Batteries.entries.length === 1
        && Batteries.entries[0].level === "critical"

    // Which entry the panel is about. A KEY and not the object: `entries` is
    // rebuilt on every reading, so a stored object would be a snapshot of the
    // charge at the moment it was clicked and the panel would stop moving.
    property string shownKey: ""

    readonly property var shownEntry: {
        for (const entry of Batteries.entries)
            if (entry.key === root.shownKey)
                return entry;
        return null;
    }

    visible: Batteries.entries.length > 0

    spacing: Theme.itemSpacing

    Repeater {
        model: Batteries.entries

        delegate: Rectangle {
            id: entry

            required property var modelData

            readonly property bool alerting: entry.modelData.level === "critical"
            readonly property color tint: root.tintFor(entry.modelData.level)

            anchors.verticalCenter: parent.verticalCenter

            implicitWidth: reading.implicitWidth + 12
            implicitHeight: Theme.groupHeight - 8
            radius: height / 2

            // A pill under the pointer, which the bare glyph did not have: the
            // reading is a button and has to look like one before it is
            // touched.
            //
            // AND A TINTED ONE WHEN IT IS NEARLY FLAT. Colouring the text
            // alone was not enough -- a red number among white ones on a bar
            // full of other marks is something you notice on the second look
            // -- but the first attempt filled the pill with solid critical and
            // that was worse: on a bar where everything else is a translucent
            // pill over glass, one opaque red block reads as an error dialog
            // that got loose. 0.18 is the same alpha, chosen the same way, as
            // the settings window's sidebar.
            //
            // Suppressed when this is the only device, because the group
            // behind it has taken the colour instead and doing both stacks one
            // tint on the other into something twice as loud as either.
            color: entry.alerting && !root.alertingAlone
                ? Qt.alpha(Theme.critical, entryMouse.containsMouse ? 0.30 : 0.18)
                : entryMouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"

            Behavior on color {
                ColorAnimation { duration: Theme.animDuration }
            }

            Row {
                id: reading

                anchors.centerIn: parent
                spacing: 5

                Text {
                    anchors.verticalCenter: parent.verticalCenter

                    text: entry.modelData.glyph
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.iconSize
                    color: entry.tint

                    Behavior on color {
                        ColorAnimation { duration: Theme.animDuration }
                    }
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter

                    text: `${entry.modelData.charge}%`
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.fontSize
                    font.weight: Theme.fontWeight
                    color: entry.tint

                    Behavior on color {
                        ColorAnimation { duration: Theme.animDuration }
                    }
                }
            }

            MouseArea {
                id: entryMouse

                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onClicked: {
                    root.shownKey = entry.modelData.key;
                    root.popout.toggleAt(entry.mapToItem(null, entry.width / 2, 0).x, detailComponent);
                }
            }
        }
    }

    Component {
        id: detailComponent

        // ---------------- The panel ----------------
        //
        // EVERYTHING THERE IS TO SAY, which is the point of it: the bar can
        // only carry one number, and the questions that number raises -- what
        // is it, is it charging, how long have I got, and for earphones WHICH
        // of the three the bar is showing -- all have answers, a click away
        // rather than in a tooltip that cannot be read at leisure.
        Column {
            id: detail

            readonly property var entry: root.shownEntry

            // Wide enough for a long product name on two lines rather
            // than three. Measured against the longest thing connected
            // here, "DualSense Wireless Controller".
            width: 300
            spacing: Theme.itemSpacing
            visible: detail.entry !== null

            Row {
                id: heading

                width: parent.width
                spacing: Theme.itemSpacing

                Text {
                    id: headingGlyph

                    anchors.verticalCenter: parent.verticalCenter

                    text: detail.entry?.glyph ?? ""
                    font.family: Theme.fontFamily
                    font.pointSize: Theme.iconSize + 6
                    color: root.tintFor(detail.entry?.level ?? "ok")
                }

                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2

                    // GIVEN A WIDTH RATHER THAN LEFT TO FIND ONE. A Row hands
                    // every child whatever it asks for, so a Column of Text
                    // asks for the width of its longest line and gets it --
                    // and "DualSense Wireless Controller" ran straight out of
                    // the panel. Nothing about the Row being width-bound
                    // reaches its children on its own.
                    width: heading.width - headingGlyph.width - heading.spacing

                    Text {
                        width: parent.width
                        // WRAPPED AND NOT ELIDED, unlike the line under it.
                        // This is the device's identity -- "DualSense
                        // Wireless Cont..." is the one thing on the panel
                        // that must not be guessed at, and a second line
                        // costs nothing here.
                        wrapMode: Text.WordWrap

                        // The manufacturer's own name for it. Nothing else on
                        // this desktop prints it, which is half the reason the
                        // panel exists: with two wireless things connected,
                        // the model is how you know WHICH one the bar is
                        // worried about.
                        text: detail.entry?.label ?? ""
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize
                        font.weight: Font.Bold
                        color: Theme.textOnSurface
                    }

                    Text {
                        width: parent.width
                        elide: Text.ElideRight

                        text: `${detail.entry?.charge ?? 0}%  ·  ${detail.entry?.stateText ?? ""}`
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize - 1
                        color: Theme.textOnSurfaceVariant
                    }
                }
            }

            // The bar the panel can afford and the one on the bar cannot: at
            // this width the number has room to be a picture too.
            Rectangle {
                width: parent.width
                height: 6
                radius: 3
                color: Theme.surfaceContainerHighest

                Rectangle {
                    width: parent.width * Math.max(0, Math.min(1, (detail.entry?.charge ?? 0) / 100))
                    height: parent.height
                    radius: parent.radius
                    color: root.tintFor(detail.entry?.level ?? "ok")

                    Behavior on width {
                        NumberAnimation { duration: Theme.animDuration }
                    }
                }
            }

            // ---------------- The pieces, when a thing has pieces ----------
            //
            // ONLY EARPHONES HAVE THESE, and they are the reason the panel is
            // worth opening for them at all: the bar shows the lower of the
            // two buds, and "which one, and how is the case doing" is exactly
            // what that number leaves out. A mouse has one battery and gets no
            // list, because a list of one is a heading.
            //
            // ONLY THE ONES THAT ANSWERED. This went back and forth twice and
            // the second answer is the right one. Dropping an absent component
            // reads as the panel forgetting the case exists -- so it was shown
            // saying "not connected", and that turned out worse: the case is
            // out of range for as long as the earphones are being worn, so
            // that row is permanent furniture that never once tells you
            // anything. It is the same rule the whole widget follows, which is
            // that a reading with nothing to say should not be on screen.
            Repeater {
                model: (detail.entry?.parts ?? []).filter(p => p.available)

                delegate: Item {
                    id: part

                    required property var modelData

                    width: detail.width
                    implicitHeight: 22

                    Text {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter

                        // "left", "right", "case" as the script writes them,
                        // capitalised here rather than there: the file is data
                        // and this is the only place it is read aloud.
                        text: part.modelData.label.charAt(0).toUpperCase()
                            + part.modelData.label.slice(1)
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize - 1
                        color: Theme.textOnSurfaceVariant
                    }

                    Text {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter

                        text: part.modelData.charging
                            ? `${part.modelData.charge}%  ·  charging`
                            : `${part.modelData.charge}%`
                        font.family: Theme.fontFamily
                        font.pointSize: Theme.fontSize - 1
                        font.weight: Theme.fontWeight
                        color: root.tintFor(part.modelData.level)
                    }
                }
            }

            Text {
                visible: (detail.entry?.remaining ?? "") !== ""

                width: parent.width
                text: detail.entry?.remaining ?? ""
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize - 1
                color: Theme.textOnSurfaceVariant
            }

            Text {
                visible: (detail.entry?.health ?? -1) >= 0

                width: parent.width
                text: `Battery health ${detail.entry?.health ?? 0}%`
                wrapMode: Text.WordWrap
                font.family: Theme.fontFamily
                font.pointSize: Theme.fontSize - 1
                color: Theme.textOnSurfaceVariant
            }
        }
    }
}
