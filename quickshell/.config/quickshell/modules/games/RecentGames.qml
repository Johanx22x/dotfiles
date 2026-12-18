// The games played last on this machine, across Steam, Lutris and Heroic,
// newest first, each with its picture and a way to start it again.
//
// EVERY LAUNCHER IS READ WHERE IT KEEPS ITS OWN BOOKS, read-only:
//
//   Steam    userdata/<account>/config/localconfig.vdf has LastPlayed and
//            Playtime for every game the account ever started, installed or
//            not. A game counts only if an appmanifest for it is in one of
//            the libraries steamapps/libraryfolders.vdf lists: that is what
//            Steam itself calls installed. Proton, the runtimes and the
//            redistributables have manifests too and are left out by name.
//            Every account that has signed in on the machine is read, and a
//            game two of them played keeps the later time.
//   Lutris   pga.db, through `sqlite3 -readonly`, so a Lutris writing at the
//            same moment is never in the way and nothing is ever written.
//   Heroic   store/timestamp.json for when and how long, and the library
//            caches in store_cache/ for the title, the runner and the art.
//
// A GAME IN TWO LAUNCHERS IS ONE GAME. Lutris can hold a Steam or an Epic game
// as an entry of its own; it is matched to the Steam app id or the Epic app
// name, and the launcher used last is the one a click goes through.
//
// PICTURES ARE ONLY ONES ALREADY ON DISK: Steam's librarycache, Lutris's
// covers and Heroic's images-cache. Nothing here goes to the network. Steam
// keeps them either at the top of appcache/librarycache/<app id>/ or one
// folder down under a hash, so that folder is listed rather than guessed.
//
// A CLICK STARTS THE GAME THROUGH ITS LAUNCHER and never runs anything from the
// files read here: the command is one of three fixed shapes, and the only part
// that comes from a file is an id checked against what such an id looks like.
//
// IT READS WHILE SOMETHING SHOWS IT: when a widget appears, when Steam or
// Heroic rewrite their files (which they do when a game closes), and every
// five minutes for Lutris, whose database is not watched. With no widget on
// any desktop nothing is read and nothing is watched.

pragma Singleton

import QtQml
import Quickshell
import Quickshell.Io
import QtQuick
import "formats.js" as Formats

Singleton {
    id: root

    // Newest first, at most eight: key, source ("steam", "lutris", "heroic"),
    // name, lastPlayed (ms since the epoch), minutes played, art (a file URL,
    // or "" when there is no picture on disk).
    property var games: []
    // False until the first read has finished, so an empty list can be told
    // apart from one not read yet.
    property bool known: false

    readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || `${Quickshell.env("HOME")}/.local/share`
    readonly property string configHome: Quickshell.env("XDG_CONFIG_HOME") || `${Quickshell.env("HOME")}/.config`
    readonly property string steam: `${root.dataHome}/Steam`
    readonly property string lutris: `${root.dataHome}/lutris`
    readonly property string heroic: `${root.configHome}/heroic`

    property int watchers: 0

    function watch(): void {
        root.watchers++;
        root.refresh();
    }

    function unwatch(): void {
        root.watchers = Math.max(0, root.watchers - 1);
    }

    // The command that starts a game, or null. Built here and not kept in
    // the list, so a theme is never handed anything to run.
    function command(key: string): var {
        const game = root.games.find(each => each.key === key);
        if (!game)
            return null;
        if (game.source === "steam" && /^\d+$/.test(game.id))
            return ["steam", `steam://rungameid/${game.id}`];
        if (game.source === "lutris" && /^\d+$/.test(game.id))
            return ["lutris", `lutris:rungameid/${game.id}`];
        if (game.source === "heroic" && /^[A-Za-z0-9_.-]+$/.test(game.id) && root.runners.includes(game.runner))
            return ["xdg-open", `heroic://launch?appName=${encodeURIComponent(game.id)}&runner=${game.runner}`];
        return null;
    }

    function launch(key: string): void {
        const argv = root.command(key);
        if (argv)
            Quickshell.execDetached(argv);
    }

    // Heroic's runners: Epic through legendary, GOG, Amazon through nile,
    // and what was added by hand.
    readonly property var runners: ["legendary", "gog", "nile", "sideload"]

    // ---------------- Reading ------------------------------------------------

    // One read at a time. A request in the middle of one is kept and made
    // when it finishes, so a change while reading is never lost.
    property bool busy: false
    property bool again: false
    property var steamFound: []
    property var lutrisFound: []
    property var heroicFound: []
    property int waiting: 0

    function refresh(): void {
        if (root.watchers <= 0)
            return;
        if (root.busy) {
            root.again = true;
            return;
        }
        root.busy = true;
        root.again = false;
        root.waiting = 3;
        guard.restart();
        users.start(["find", "-H", `${root.steam}/userdata`, "-mindepth", "3", "-maxdepth", "3", "-path", "*/config/localconfig.vdf"]);
        lutrisRun.start(["sqlite3", "-readonly", "-json", `${root.lutris}/pga.db`,
            "select id, slug, name, lastplayed, playtime, service, service_id from games where installed = 1 and lastplayed > 0 order by lastplayed desc limit 8"]);
        heroicRun.start(["jq", "-c", "-n", "[inputs | (if type == \"array\" then .[] else (.library // .games // [])[] end) | select(type == \"object\" and .is_installed == true) | {app_name, title, runner, art_cover, art_square}]",
            `${root.heroic}/store_cache/legendary_library.json`, `${root.heroic}/store_cache/gog_library.json`,
            `${root.heroic}/store_cache/nile_library.json`, `${root.heroic}/sideload_apps/library.json`]);
    }

    function arrived(): void {
        root.waiting--;
        if (root.waiting === 0)
            root.merge();
    }

    // Debounced, because Steam rewrites localconfig.vdf more than once as a
    // game closes.
    function soon(): void {
        if (root.watchers > 0)
            settle.restart();
    }

    function lines(text: string): var {
        return text.split("\n").filter(line => line !== "");
    }

    // ---------------- Steam --------------------------------------------------

    // The accounts' localconfig.vdf files. A FileView each, which is also
    // what notices Steam writing them.
    property var configPaths: []

    Instantiator {
        id: configs

        model: root.configPaths

        FileView {
            required property string modelData

            path: modelData
            blockLoading: true
            printErrors: false
            watchChanges: root.watchers > 0
            onFileChanged: {
                reload();
                root.soon();
            }
        }
    }

    FileView {
        id: libraries

        path: `${root.steam}/steamapps/libraryfolders.vdf`
        blockLoading: true
        printErrors: false
    }

    // When each app was last played and for how long, across every account.
    property var steamPlayed: ({})

    function readSteam(paths: var): void {
        // Only when they changed: a new list remakes every FileView, and
        // with them what they are watching.
        if (JSON.stringify(paths) !== JSON.stringify(root.configPaths))
            root.configPaths = paths;
        const played = {};
        for (let i = 0; i < configs.count; i++) {
            const view = configs.objectAt(i);
            view.reload();
            const apps = Formats.dig(Formats.parse(view.text()), ["UserLocalConfigStore", "Software", "Valve", "Steam", "apps"]);
            if (!apps || typeof apps !== "object")
                continue;
            for (const id of Object.keys(apps)) {
                const last = Number(Formats.child(apps[id], "LastPlayed") ?? 0);
                if (!/^\d+$/.test(id) || !(last > 0) || (played[id]?.last ?? 0) >= last)
                    continue;
                played[id] = { last: last, minutes: Number(Formats.child(apps[id], "Playtime") ?? 0) || 0 };
            }
        }
        root.steamPlayed = played;

        libraries.reload();
        const folders = Formats.child(Formats.parse(libraries.text()), "libraryfolders") ?? {};
        const places = Object.keys(folders).map(key => Formats.child(folders[key], "path")).filter(path => typeof path === "string" && path.startsWith("/"));
        const ids = Object.keys(played);
        if (places.length === 0 || ids.length === 0) {
            root.steamFound = [];
            root.arrived();
            return;
        }
        const files = [];
        for (const place of places)
            for (const id of ids)
                files.push(`${place}/steamapps/appmanifest_${id}.acf`);
        // The first "name" line of each manifest that exists. -s because most
        // of these do not: a game played once and uninstalled.
        manifests.start(["grep", "-s", "-H", "-m1", "-F", "\"name\"", ...files]);
    }

    function readManifests(text: string): void {
        const found = [];
        const seen = {};
        for (const line of root.lines(text)) {
            const match = /appmanifest_(\d+)\.acf:\s*"name"\s+"((?:[^"\\]|\\.)*)"/.exec(line);
            if (!match || seen[match[1]])
                continue;
            const name = match[2].replace(/\\(.)/g, "$1");
            seen[match[1]] = true;
            if (/^(Proton\b|Steam Linux Runtime|Steamworks Common Redistributables)/.test(name))
                continue;
            const played = root.steamPlayed[match[1]];
            found.push({ key: `steam:${match[1]}`, source: "steam", id: match[1], name: name, lastPlayed: played.last * 1000, minutes: played.minutes });
        }
        root.steamFound = found;
        root.arrived();
    }

    // ---------------- Lutris -------------------------------------------------

    function readLutris(text: string): void {
        let rows = [];
        try {
            rows = JSON.parse(text || "[]");
        } catch (error) {
            rows = [];
        }
        root.lutrisFound = Array.from(rows).filter(row => row && row.id > 0 && row.lastplayed > 0).map(row => {
            // The same game when Lutris only holds it for another launcher.
            const twin = row.service === "steam" && /^\d+$/.test(row.service_id ?? "") ? `steam:${row.service_id}`
                : row.service === "egs" && row.service_id ? `heroic:${row.service_id}` : `lutris:${row.id}`;
            return { key: twin, source: "lutris", id: String(row.id), name: row.name ?? "", lastPlayed: row.lastplayed * 1000,
                minutes: Math.round((row.playtime ?? 0) * 60), slug: /^[a-z0-9-]+$/.test(row.slug ?? "") ? row.slug : "" };
        });
        root.arrived();
    }

    // ---------------- Heroic -------------------------------------------------

    FileView {
        id: timestamps

        path: `${root.heroic}/store/timestamp.json`
        blockLoading: true
        printErrors: false
        watchChanges: root.watchers > 0
        onFileChanged: {
            reload();
            root.soon();
        }
    }

    function readHeroic(text: string): void {
        let library = [];
        let times = {};
        try {
            library = JSON.parse(text || "[]");
        } catch (error) {
            library = [];
        }
        timestamps.reload();
        try {
            times = JSON.parse(timestamps.text() || "{}");
        } catch (error) {
            times = {};
        }
        const found = [];
        for (const game of Array.from(library)) {
            const time = times?.[game.app_name];
            const last = Date.parse(time?.lastPlayed ?? "");
            if (!time || !(last > 0) || !root.runners.includes(game.runner))
                continue;
            found.push({ key: `heroic:${game.app_name}`, source: "heroic", id: game.app_name, runner: game.runner, name: game.title ?? game.app_name,
                lastPlayed: last, minutes: Number(time.totalPlayed ?? 0) || 0, covers: [game.art_cover, game.art_square].filter(url => typeof url === "string" && url !== "") });
        }
        root.heroicFound = found;
        root.arrived();
    }

    // ---------------- Together -----------------------------------------------

    property var picked: []

    function merge(): void {
        const byKey = {};
        for (const game of [...root.steamFound, ...root.lutrisFound, ...root.heroicFound]) {
            const other = byKey[game.key];
            if (!other) {
                byKey[game.key] = game;
                continue;
            }
            const newer = other.lastPlayed >= game.lastPlayed ? other : game;
            byKey[game.key] = Object.assign({}, newer, { minutes: Math.max(other.minutes, game.minutes), slug: other.slug || game.slug,
                covers: other.covers ?? game.covers });
        }
        const picked = Object.values(byKey).sort((a, b) => b.lastPlayed - a.lastPlayed).slice(0, 8);
        // Where a picture might be, for each: a folder to list for Steam,
        // the exact files for the other two.
        const starts = [];
        for (const game of picked) {
            if (game.key.startsWith("steam:"))
                starts.push(`${root.steam}/appcache/librarycache/${game.key.slice(6)}`);
            if (game.slug)
                starts.push(`${root.lutris}/coverart/${game.slug}.jpg`, `${root.lutris}/banners/${game.slug}.jpg`);
            for (const url of game.covers ?? [])
                starts.push(`${root.heroic}/images-cache/${Formats.sha256(url)}`);
        }
        root.picked = picked;
        if (starts.length === 0)
            root.publish([]);
        else
            art.start(["find", "-H", ...starts, "-maxdepth", "2", "-type", "f"]);
    }

    // Steam's names for its pictures, best first for a tile that is close to
    // square: the hero is the wide art with no logo on it, the header has the
    // logo but is wide too, and the tall capsule loses most of itself.
    readonly property var steamArt: ["library_hero.jpg", "library_header.jpg", "header.jpg", "library_600x900.jpg", "library_capsule.jpg"]

    function fileUrl(path: string): string {
        return `file://${encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F")}`;
    }

    function publish(files: var): void {
        const out = root.picked.map(game => {
            let path = "";
            if (game.key.startsWith("steam:")) {
                const folder = `${root.steam}/appcache/librarycache/${game.key.slice(6)}/`;
                const mine = files.filter(file => file.startsWith(folder));
                for (const name of root.steamArt) {
                    path = mine.find(file => file.endsWith(`/${name}`)) ?? "";
                    if (path)
                        break;
                }
            }
            if (!path && game.slug)
                path = [`${root.lutris}/coverart/${game.slug}.jpg`, `${root.lutris}/banners/${game.slug}.jpg`].find(file => files.includes(file)) ?? "";
            if (!path)
                path = (game.covers ?? []).map(url => `${root.heroic}/images-cache/${Formats.sha256(url)}`).find(file => files.includes(file)) ?? "";
            return { key: game.key, source: game.source, id: game.id, runner: game.runner ?? "", name: game.name, lastPlayed: game.lastPlayed,
                minutes: game.minutes, art: path ? root.fileUrl(path) : "" };
        });
        // Only a list that changed is handed on, so a read that found the same
        // games does not make every tile decode its picture again.
        if (JSON.stringify(out) !== JSON.stringify(root.games))
            root.games = out;
        root.known = true;
        root.finish();
    }

    function finish(): void {
        guard.stop();
        root.busy = false;
        if (root.again)
            root.refresh();
    }

    // ---------------- Processes ----------------------------------------------

    // A run is read when BOTH its exit code and the end of its output have
    // arrived; Quickshell sends the two separately and in no promised order.
    // Once, even if both somehow come twice.
    // The code itself is not looked at: find and grep say 1 or 2 for a path
    // that is not there, which here is the usual case and not a failure.
    component Run: Process {
        id: run

        property var code: null
        property var text: null
        signal settled

        property bool over: false

        function start(argv: var): void {
            run.code = null;
            run.text = null;
            run.over = false;
            run.command = argv;
            run.running = true;
        }

        function arrive(): void {
            if (!run.over && run.code !== null && run.text !== null) {
                run.over = true;
                run.settled();
            }
        }

        // A program that is not installed stops running without ever
        // exiting, and then neither an exit code nor the end of the output
        // comes. A run that really ran has its exit code by the time it
        // stops. Not checked at start(): during startup a Process only
        // begins once the shell has finished loading, so running reads false
        // there for a program that is about to start. It reads as nothing
        // found, so a machine without Lutris still shows its Steam games.
        onRunningChanged: {
            if (!run.running)
                Qt.callLater(() => {
                    if (run.code === null && !run.running) {
                        run.code = -1;
                        run.text = run.text ?? "";
                        run.arrive();
                    }
                });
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
        id: users

        onSettled: root.readSteam(root.lines(text))
    }

    Run {
        id: manifests

        onSettled: root.readManifests(text)
    }

    Run {
        id: lutrisRun

        onSettled: root.readLutris(text)
    }

    Run {
        id: heroicRun

        onSettled: root.readHeroic(text)
    }

    Run {
        id: art

        onSettled: root.publish(root.lines(text))
    }

    // In case a run is lost some other way: without this the first read
    // that never finished would be the last one.
    Timer {
        id: guard

        interval: 20 * 1000
        onTriggered: {
            root.waiting = -1000;
            root.known = true;
            root.finish();
        }
    }

    Timer {
        id: settle

        interval: 2000
        onTriggered: root.refresh()
    }

    Timer {
        interval: 5 * 60 * 1000
        repeat: true
        running: root.watchers > 0
        onTriggered: root.refresh()
    }
}
