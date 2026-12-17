// What every drawing of a settings row starts from: where it stands in its group, the
// hairline over it, and the rounded plate of the few that stand outside any section.

import QtQuick
import qs.themes.mac

Item {
    id: root

    property var place: null

    readonly property bool alone: root.place?.alone ?? false
    readonly property string before: root.place?.before ?? ""
    readonly property real indent: root.place?.indent ?? 0

    property int pad: 14
    readonly property real lead: root.pad + root.indent

    // Whether it wants a hairline over it and, when it stands alone, a plate under it.
    property bool lined: true
    property bool plated: true

    function ink(tone: string, ordinary: color): color {
        switch (tone) {
        case "good":     return Mac.green;
        case "warning":  return Mac.amber;
        case "critical": return Mac.red;
        case "muted":    return Mac.dim;
        }
        return ordinary;
    }

    opacity: root.enabled ? 1 : 0.45

    Rectangle {
        anchors.fill: parent
        visible: root.alone && root.plated
        radius: 12
        color: Mac.film
    }

    Rectangle {
        x: root.lead
        width: root.width - x - root.pad
        height: 1
        visible: root.lined && !root.alone && root.before !== "" && root.before !== "divider"
        color: Mac.line
    }
}
