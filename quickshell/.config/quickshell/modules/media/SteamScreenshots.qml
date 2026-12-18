// The latest screenshots Steam took, newest first, and the name of the game
// the newest one is from.
//
// WHERE STEAM KEEPS THEM: userdata/<account>/760/remote/<appid>/screenshots/,
// one folder per Steam account that ever signed in on this machine, with a
// thumbnail of each in thumbnails/ beside it. The accounts are not looked up
// anywhere: one find over userdata, at exactly that depth, lists every
// account's at once, so a second account needs nothing, and thumbnails/,
// a level deeper, is never matched. The ids in those paths are never logged.
//
// ASKED, NOT WATCHED, when a widget appears and every three minutes while one
// is shown. 760/screenshots.vdf is Steam's own list and would be the thing to
// watch, but Steam rewrites its files by replacing them, and a FileView
// stops hearing about a file whose inode was swapped; a missed screenshot
// that never shows up is worse than one that shows up a few minutes late.
// The find reads about a hundred directory entries.
//
// THE GAME'S NAME COMES FROM ITS appmanifest, the file Steam keeps for every
// installed game in the steamapps/ of whichever library holds it. The
// libraries are the ones libraryfolders.vdf lists, and Steam's own folder,
// which is one even when the list leaves it out. A game that was uninstalled
// since, or a non-Steam shortcut, has no manifest, and then there is no name
// rather than a number nobody reads.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    readonly property int shown: 3

    readonly property string steam: `${Quickshell.env("XDG_DATA_HOME") || `${Quickshell.env("HOME")}/.local/share`}/Steam`

    // The newest screenshots: path, thumb (Steam's small copy), appid, and
    // time (ms since the epoch).
    property var shots: []
    // The newest one's game, or "" when it is not known.
    property string game: ""
    property double checkedAt: 0
    readonly property bool known: root.checkedAt > 0

    property var libraries: []

    property int watchers: 0

    function watch(): void {
        root.watchers++;
        if (Date.now() - root.checkedAt > 60 * 1000)
            root.check();
    }

    function unwatch(): void {
        root.watchers = Math.max(0, root.watchers - 1);
    }

    function check(): void {
        if (!scan.running)
            scan.running = true;
    }

    // Only one of Steam's screenshots, by its absolute path.
    function open(path: string): void {
        if (path.startsWith(`${root.steam}/userdata/`) && path.endsWith(".jpg") && !path.includes("/../"))
            Quickshell.execDetached(["xdg-open", path]);
    }

    function url(path: string): string {
        return `file://${path.split("/").map(encodeURIComponent).join("/")}`;
    }

    // "Just now", "12 min ago", "3 h ago", "Yesterday", "4 days ago", then
    // the date.
    function ago(time: double, now: date): string {
        const minutes = Math.floor((now.getTime() - time) / 60000);
        if (minutes < 1)
            return "Just now";
        if (minutes < 60)
            return `${minutes} min ago`;
        const day = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
        const then = new Date(time);
        const days = Math.round((day - new Date(then.getFullYear(), then.getMonth(), then.getDate()).getTime()) / 86400000);
        if (days <= 0)
            return `${Math.floor(minutes / 60)} h ago`;
        if (days === 1)
            return "Yesterday";
        if (days < 7)
            return `${days} days ago`;
        return Qt.formatDateTime(then, "MMM d");
    }

    // Steam names a screenshot by the local moment it was taken,
    // YYYYMMDDHHMMSS_<n>.jpg; the mtime says the same unless the file was
    // copied or imported.
    function stamp(name: string, modified: double): double {
        const m = /^(\d{4})(\d{2})(\d{2})(\d{2})(\d{2})(\d{2})_\d+\.jpg$/.exec(name);
        if (!m)
            return modified;
        return new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]).getTime();
    }

    function read(text: string): void {
        const all = [];
        for (const line of text.split("\n")) {
            const tab = line.indexOf("\t");
            if (tab < 0)
                continue;
            const path = line.slice(tab + 1);
            const parts = path.split("/");
            const name = parts[parts.length - 1];
            const dir = parts.slice(0, -1).join("/");
            all.push({
                path: path,
                thumb: `${dir}/thumbnails/${name}`,
                appid: parts[parts.length - 3],
                time: root.stamp(name, parseFloat(line.slice(0, tab)) * 1000)
            });
        }
        all.sort((a, b) => b.time - a.time);
        const next = all.slice(0, root.shown);
        root.checkedAt = Date.now();
        if (next.length === root.shots.length && next.every((shot, i) => shot.path === root.shots[i].path))
            return;
        root.shots = next;
        root.name();
    }

    // -H: Steam's folder is often a link (~/.steam/root is one), and find
    // does not go through a link it was handed unless told to.
    Process {
        id: scan

        command: ["find", "-H", `${root.steam}/userdata`, "-mindepth", "6", "-maxdepth", "6",
            "-path", "*/760/remote/*/screenshots/*.jpg", "-type", "f", "-printf", "%T@\t%p\n"]
        stdout: StdioCollector {
            onStreamFinished: root.read(text)
        }
    }

    Timer {
        interval: 3 * 60 * 1000
        repeat: true
        running: root.watchers > 0
        onTriggered: root.check()
    }

    // ---------------- The game's name --------------------------------------

    FileView {
        id: folders

        path: `${root.steam}/steamapps/libraryfolders.vdf`
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            const paths = [root.steam];
            const pattern = /^\s*"path"\s+"((?:[^"\\]|\\.)*)"/gm;
            const text = folders.text();
            for (let m = pattern.exec(text); m !== null; m = pattern.exec(text)) {
                const path = m[1].replace(/\\(.)/g, "$1");
                if (path.startsWith("/") && !paths.includes(path))
                    paths.push(path);
            }
            root.libraries = paths;
            root.name();
        }
        onLoadFailed: {
            root.libraries = [root.steam];
            root.name();
        }
    }

    function name(): void {
        const appid = root.shots[0]?.appid ?? "";
        if (!/^\d+$/.test(appid) || root.libraries.length === 0) {
            root.game = "";
            return;
        }
        // One asking at a time: an answer for a screenshot that is no longer
        // the newest asks again for the one that is.
        if (namer.running)
            return;
        namer.appid = appid;
        namer.command = ["grep", "-h", "-s", "-m", "1", "-E", "--", "^\\s*\"name\"\\s"]
            .concat(root.libraries.map(library => `${library}/steamapps/appmanifest_${appid}.acf`));
        namer.running = true;
    }

    // -s: the libraries that do not hold the game say so on stderr, and that
    // is the expected answer from all but one of them.
    Process {
        id: namer

        property string appid: ""

        stdout: StdioCollector {
            onStreamFinished: {
                if (namer.appid !== (root.shots[0]?.appid ?? "")) {
                    Qt.callLater(root.name);
                    return;
                }
                const m = /^\s*"name"\s+"((?:[^"\\]|\\.)*)"/.exec(text);
                root.game = m ? m[1].replace(/\\(.)/g, "$1") : "";
            }
        }
    }
}
