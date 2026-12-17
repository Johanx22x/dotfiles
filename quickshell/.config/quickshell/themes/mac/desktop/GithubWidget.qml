pragma ComponentBehavior: Bound

import QtQuick
import qs
import qs.modules.github
import qs.themes.mac
import "../components"

// The GitHub account's year, in the accent and not in GitHub's green. Small,
// the last seven weeks and the streak; medium, a quarter and today; large,
// four months, today, the week and the streak, and the latest pull requests
// and star. A click opens the profile, and a pull request opens itself.
Widget {
    id: root

    Component.onCompleted: GithubActivity.watch()
    Component.onDestruction: GithubActivity.unwatch()

    readonly property bool small: root.size === "S"
    readonly property bool large: root.size === "L"

    // Level 0 is the film of the glass, so an empty day is still a cell.
    function shade(level: int): color {
        return level <= 0 ? Mac.film2 : Qt.alpha(Theme.primary, [0, 0.35, 0.55, 0.78, 1][level]);
    }

    // The weeks, newest on the right, each column top to bottom from Sunday.
    component Weeks: Row {
        id: grid

        property int count: 7
        property real side: 8
        property real gap: 2

        spacing: grid.gap

        Repeater {
            model: GithubActivity.weeks.slice(-grid.count)

            Column {
                id: week

                required property var modelData

                spacing: grid.gap

                Repeater {
                    model: week.modelData

                    Rectangle {
                        required property int modelData

                        width: grid.side
                        height: grid.side
                        radius: 2
                        color: root.shade(modelData)
                    }
                }
            }
        }
    }

    component Figure: Column {
        property string value: ""
        property string name: ""

        Label { text: parent.value; size: 20; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
        Label { text: parent.name; size: 11; color: Mac.quiet }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: GithubActivity.open(GithubActivity.profile)
    }

    // Before the first answer, or when gh could not give one.
    Column {
        anchors.centerIn: parent
        width: parent.width
        spacing: 4
        visible: !GithubActivity.known

        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: "GitHub"
            size: 13
            font.weight: Font.DemiBold
        }
        Label {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: GithubActivity.failed ? "Sign in with gh auth login" : "Asking GitHub"
            size: 11
            color: Mac.quiet
        }
    }

    // ---------------- Small ----------------------------------------------

    Item {
        anchors.fill: parent
        visible: GithubActivity.known && root.small

        Weeks { anchors.horizontalCenter: parent.horizontalCenter; count: 7; side: 8; gap: 2 }
        Row {
            anchors.bottom: parent.bottom
            spacing: 5

            Label { id: streak; text: GithubActivity.streak; size: 24; font.weight: Font.DemiBold; font.features: ({ tnum: 1 }) }
            Label {
                anchors.baseline: streak.baseline
                text: "day streak"
                size: 11
                color: Mac.quiet
            }
        }
    }

    // ---------------- Medium ---------------------------------------------

    Item {
        anchors.fill: parent
        visible: GithubActivity.known && root.size === "M"

        Weeks { id: quarter; anchors.verticalCenter: parent.verticalCenter; count: 13; side: 10; gap: 3 }
        Item {
            anchors.left: quarter.right
            anchors.leftMargin: 10
            anchors.right: parent.right
            height: parent.height

            Label { text: "GitHub"; size: 13; font.weight: Font.DemiBold; color: Mac.quiet }
            Figure { anchors.bottom: parent.bottom; value: GithubActivity.today; name: "today" }
        }
    }

    // ---------------- Large ----------------------------------------------

    Column {
        anchors.fill: parent
        visible: GithubActivity.known && root.large
        spacing: 10

        Item {
            width: parent.width
            height: caption.implicitHeight

            Label { id: caption; text: "GitHub"; size: 13; font.weight: Font.DemiBold; color: Mac.quiet }
            Label {
                anchors.right: parent.right
                text: `${GithubActivity.total.toLocaleString(Qt.locale(), "f", 0)} this year`
                size: 12
                color: Mac.quiet
                font.features: ({ tnum: 1 })
            }
        }
        Weeks { count: 17; gap: 3; side: (parent.width - 16 * 3) / 17 }
        Row {
            width: parent.width

            Figure { width: parent.width / 3; value: GithubActivity.today; name: "today" }
            Figure { width: parent.width / 3; value: GithubActivity.week; name: "this week" }
            Figure { width: parent.width / 3; value: `${GithubActivity.streak} d`; name: "streak" }
        }
        Column {
            width: parent.width
            spacing: 5

            Repeater {
                model: GithubActivity.pulls.slice(0, GithubActivity.star ? 1 : 2)

                Row {
                    id: pull

                    required property var modelData

                    width: parent.width
                    spacing: 7

                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        width: 8
                        height: 8
                        radius: 4
                        color: pull.modelData.state === "MERGED" ? Mac.green : pull.modelData.state === "OPEN" ? Theme.primary : Mac.quiet
                    }
                    Label {
                        width: parent.width - 15
                        text: `#${pull.modelData.number} ${pull.modelData.title}`
                        size: 12

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: GithubActivity.open(pull.modelData.url)
                        }
                    }
                }
            }
            Row {
                width: parent.width
                spacing: 7
                visible: GithubActivity.star !== null

                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: Mac.amber }
                Label {
                    width: parent.width - 15
                    text: GithubActivity.star ? `Latest star: ${GithubActivity.star.repo} · ${Qt.formatDate(new Date(GithubActivity.star.at), "MMM d")}` : ""
                    size: 12
                }
            }
        }
    }
}
