// How many packages have a newer version: the repositories and the AUR,
// counted apart.
//
// READ-ONLY BY CONSTRUCTION. checkupdates syncs a copy of the package
// database into a temporary directory and asks that one, so the real database
// is never synced on its own -- a `pacman -Sy` behind a widget is how a
// partial upgrade starts. `yay -Qua` only asks the AUR. Neither needs root,
// and nothing here ever installs anything: the count is a number to read.
//
// IT COUNTS WHILE SOMETHING SHOWS IT. Unlike the installer's check, which
// answers a question that only changes when somebody changes the machine,
// this one changes upstream on its own, so it does poll -- but only while a
// widget holds it, every three hours, and when a widget appears and the last
// answer is older than half an hour. Each run costs two network requests and
// about two seconds.
//
// checkupdates says how it went by its exit code: 0 there are updates, 2
// there are none, anything else it could not tell (usually no network). An
// error is kept apart from "none", so a laptop offline never reads as up to
// date.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // -1 until the first answer, and after a failure.
    property int repo: -1
    property int aur: -1
    property bool failed: false
    property double checkedAt: 0
    readonly property bool checking: repoRun.running || aurRun.running
    readonly property bool known: root.repo >= 0

    property int watchers: 0

    function watch(): void {
        root.watchers++;
        root.checkIfStale();
    }

    function unwatch(): void {
        root.watchers = Math.max(0, root.watchers - 1);
    }

    function check(): void {
        if (root.checking)
            return;
        repoRun.code = null;
        repoRun.text = null;
        aurRun.code = null;
        aurRun.text = null;
        repoRun.running = true;
        aurRun.running = true;
    }

    function checkIfStale(): void {
        if (Date.now() - root.checkedAt > 30 * 60 * 1000)
            root.check();
    }

    function lines(text: string): int {
        return text.split("\n").filter(line => line.trim() !== "").length;
    }

    // A run is read when BOTH its exit code and the end of its output have
    // arrived. Quickshell sends the two separately and in no promised order.
    component Run: Process {
        id: run

        property var code: null
        property var text: null
        signal settled

        function arrive(): void {
            if (run.code !== null && run.text !== null)
                run.settled();
        }

        stdout: StdioCollector {
            onStreamFinished: {
                run.text = text;
                run.arrive();
            }
        }
        onExited: exitCode => {
            run.code = exitCode;
            run.arrive();
        }
    }

    Run {
        id: repoRun

        command: ["checkupdates", "--nocolor"]
        onSettled: {
            root.checkedAt = Date.now();
            root.failed = code !== 0 && code !== 2;
            root.repo = root.failed ? -1 : code === 2 ? 0 : root.lines(text);
        }
    }

    // stderr is left alone: yay writes its warnings there, and only the
    // lines that name a package count. 1 with no output is taken as nothing
    // newer, which is what pacman -Qu, whose flags these are, says that way.
    Run {
        id: aurRun

        command: ["yay", "-Qua"]
        onSettled: root.aur = code === 0 || code === 1 ? root.lines(text) : -1
    }

    Timer {
        interval: 3 * 60 * 60 * 1000
        repeat: true
        running: root.watchers > 0
        onTriggered: root.check()
    }
}
