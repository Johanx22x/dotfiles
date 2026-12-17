pragma ComponentBehavior: Bound

import QtQuick
import qs.modules.notifications
import qs.modules.dock
import qs.themes.mac
import "../components" as Mine

// What arrived, whether it was shown or silenced. A row here is a record: the
// app is not told anything about it any more, so there is nothing to click.
Item {
    id: root

    readonly property string side: "right"
    readonly property int radius: 20
    readonly property var entries: NotificationState.history

    implicitWidth: 336
    implicitHeight: 30 + 28 + (root.entries.length > 0 ? Math.min(560, list.contentHeight) + 10 : 72)

    Component.onCompleted: NotificationState.markRead()

    // Words for how long ago, worked out when the panel opens. It closes before
    // "2 min" has time to be wrong.
    function ago(time: real): string {
        const minutes = Math.floor((Date.now() - time) / 60000);
        if (minutes < 1)
            return "now";
        if (minutes < 60)
            return `${minutes} min`;
        const hours = Math.floor(minutes / 60);
        return hours < 24 ? `${hours} h` : Qt.formatDate(new Date(time), "d MMM");
    }

    Mine.Label {
        x: 18
        y: 14
        height: 30
        text: "Notifications"
        font.weight: Font.DemiBold
    }

    Mine.PillButton {
        anchors.right: parent.right
        anchors.rightMargin: 14
        y: 14
        implicitHeight: 30
        size: 13
        visible: root.entries.length > 0
        text: "Clear all"
        onClicked: NotificationState.clearHistory()
    }

    Mine.Label {
        y: 58
        width: parent.width
        height: 50
        visible: root.entries.length === 0
        horizontalAlignment: Text.AlignHCenter
        text: "No notifications"
        size: 13
        color: Mac.dim
    }

    ListView {
        id: list

        x: 14
        y: 54
        width: parent.width - 28
        height: parent.height - y - 14
        clip: true
        spacing: 8
        boundsBehavior: Flickable.StopAtBounds
        model: root.entries

        delegate: Rectangle {
            id: entry

            required property var modelData

            width: list.width
            height: Math.max(40, words.implicitHeight) + 24
            radius: 16
            color: Mac.film

            Mine.AppIcon {
                id: icon

                x: 12
                anchors.verticalCenter: parent.verticalCenter
                size: 40
                icon: entry.modelData.appIcon || DockState.entryOf(entry.modelData.appName)?.icon || ""
            }
            Column {
                id: words

                anchors.left: icon.right
                anchors.leftMargin: 12
                anchors.right: when.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                Mine.Label {
                    width: parent.width
                    text: entry.modelData.summary || entry.modelData.appName
                    font.weight: Font.DemiBold
                    color: entry.modelData.critical ? "#ff6961" : Mac.ink
                }
                Mine.Label {
                    width: parent.width
                    visible: text !== ""
                    text: entry.modelData.body
                    textFormat: Text.StyledText
                    size: 13
                    font.weight: Font.Normal
                    color: Mac.dim
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                }
            }
            Mine.Label {
                id: when

                anchors.right: parent.right
                anchors.rightMargin: 14
                y: 12
                text: root.ago(entry.modelData.time)
                size: 12.5
                font.weight: Font.Normal
                color: Mac.dim
            }
        }
    }
}
