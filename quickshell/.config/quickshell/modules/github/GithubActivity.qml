// What the signed-in GitHub account has been doing: the year of
// contributions, day by day, the latest pull requests, and the latest star
// on one of its repositories.
//
// THROUGH gh AND NOTHING ELSE. One `gh api graphql` with a fixed query,
// passed as an argument list; the shell never reads gh's token, its config
// or the keyring, and nothing it gets back is put into a command. Without gh,
// or with gh signed out, the widget says so.
//
// A COLOUR LEVEL AND NOT A COLOUR. GitHub answers each day with a level,
// none and the four quartiles of the year, and with a colour that is always
// GitHub's green. The level is kept and the colour dropped, so the theme
// paints it, and an outlier day does not wash every other day out, which a
// scale from the counts would do.
//
// PRIVATE WORK IS COUNTED ONLY IF gh MAY SEE IT. GitHub needs the read:user
// scope for that, and gh does not ask for it when it signs in:
// `gh auth refresh -s read:user` adds it.
//
// IT ASKS WHILE SOMETHING SHOWS IT, every thirty minutes, and when a widget
// appears with an answer older than ten. The query costs one point of the
// five thousand an hour gh is allowed.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Every day of the last year, oldest first: date, count and level 0-4.
    property var days: []
    // The same days as GitHub draws them: a list of weeks, Sunday first, each
    // a list of levels. The last week is the one going on, and is short.
    property var weeks: []
    property int total: 0
    // The latest pull requests, newest first: number, title, state, url, repo.
    property var pulls: []
    // The latest star given to one of the account's repositories, or null.
    property var star: null
    property string profile: ""

    property bool failed: false
    property double checkedAt: 0
    readonly property bool checking: run.running
    readonly property bool known: root.days.length > 0

    readonly property int today: root.known ? root.days[root.days.length - 1].count : 0
    readonly property int week: root.days.slice(-7).reduce((sum, day) => sum + day.count, 0)

    // Days in a row with something done, up to today. A today with nothing
    // yet does not break it: the day is not over.
    readonly property int streak: {
        let n = 0;
        for (let i = root.days.length - 1; i >= 0; i--) {
            if (root.days[i].count > 0)
                n++;
            else if (i !== root.days.length - 1)
                break;
        }
        return n;
    }

    property int watchers: 0

    function watch(): void {
        root.watchers++;
        if (Date.now() - root.checkedAt > 10 * 60 * 1000)
            root.check();
    }

    function unwatch(): void {
        root.watchers = Math.max(0, root.watchers - 1);
    }

    function check(): void {
        if (!run.running)
            run.running = true;
    }

    // Only pages on github.com are opened: the URLs come from the network.
    function open(url: string): void {
        if (url.startsWith("https://github.com/"))
            Quickshell.execDetached(["xdg-open", url]);
    }

    readonly property var levels: ({ NONE: 0, FIRST_QUARTILE: 1, SECOND_QUARTILE: 2, THIRD_QUARTILE: 3, FOURTH_QUARTILE: 4 })

    function read(text: string): void {
        let viewer = null;
        try {
            viewer = JSON.parse(text).data.viewer;
        } catch (error) {
            viewer = null;
        }
        root.checkedAt = Date.now();
        if (!viewer) {
            root.failed = true;
            return;
        }
        const calendar = viewer.contributionsCollection.contributionCalendar;
        const out = [];
        for (const week of calendar.weeks)
            for (const day of week.contributionDays)
                out.push({ date: day.date, count: day.contributionCount, level: root.levels[day.contributionLevel] ?? 0 });
        root.days = out;
        root.weeks = Array.from(calendar.weeks).map(week => Array.from(week.contributionDays).map(day => root.levels[day.contributionLevel] ?? 0));
        root.total = calendar.totalContributions;
        root.profile = viewer.url ?? "";
        root.pulls = Array.from(viewer.pullRequests.nodes).reverse().map(pull => ({
            number: pull.number, title: pull.title, state: pull.state, url: pull.url, repo: pull.repository.name
        }));
        const stars = Array.from(viewer.repositories.nodes)
            .filter(repo => repo.stargazers.edges.length > 0)
            .map(repo => ({ repo: repo.name, at: repo.stargazers.edges[0].starredAt }))
            .sort((a, b) => a.at < b.at ? 1 : -1);
        root.star = stars[0] ?? null;
        root.failed = false;
    }

    Process {
        id: run

        command: ["gh", "api", "graphql", "-f", "query=query { viewer { url contributionsCollection { contributionCalendar { totalContributions weeks { contributionDays { date contributionCount contributionLevel } } } } pullRequests(last: 3, orderBy: {field: UPDATED_AT, direction: ASC}) { nodes { number title state url repository { name } } } repositories(first: 20, ownerAffiliations: OWNER, orderBy: {field: STARGAZERS, direction: DESC}) { nodes { name stargazers(last: 1, orderBy: {field: STARRED_AT, direction: ASC}) { edges { starredAt } } } } } }"]
        stdout: StdioCollector {
            onStreamFinished: root.read(text)
        }
    }

    Timer {
        interval: 30 * 60 * 1000
        repeat: true
        running: root.watchers > 0
        onTriggered: root.check()
    }
}
