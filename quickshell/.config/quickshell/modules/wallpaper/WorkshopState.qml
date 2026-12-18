// Wallpaper Engine videos from the Steam Workshop: the search, its filters, the
// results and the one download in flight.
//
// Everything here goes through `wallpaper-workshop`, the script that does the
// talking to Steam; this file only keeps what it said, the way WallpaperLibrary
// keeps what the folder says. A theme draws it -- the Mac carousel has it as a
// second tab -- and nothing here decides how.
//
// ONE DOWNLOAD AT A TIME. steamcmd keeps one login session per run, and two
// runs over the same install folder fight over its manifest. A second request
// while one is going waits in `queued` and starts when the first ends.
//
// WHAT A RESULT IS. The same shape as a WallpaperLibrary entry, so a theme can
// hand either to the same picture -- name, path, video, workshop, thumbUrl,
// previewUrl, fullUrl -- plus the Workshop's own id, size, rating, votes,
// subscriptions, downloaded and url. thumbUrl and fullUrl are the preview Steam
// serves, often an animated GIF; previewUrl is empty because there is no folder
// of frames for something not downloaded yet.
//
// NO BRACES IN THIS HEADER. Quickshell decides a file is a singleton by reading
// down to `pragma Singleton`, and a brace on the way stops it: the file then
// loads as a plain type, every property reads undefined, and nothing says so.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import qs

Singleton {
    id: root

    // ---- the search ----

    property string query: ""
    property string sort: "trend"
    property int days: 7
    property string resolution: ""
    property var tags: []
    property bool mature: false

    readonly property var sorts: [
        { value: "trend", label: "Trending" },
        { value: "top", label: "Top rated" },
        { value: "new", label: "Newest" },
        { value: "subs", label: "Most subscribed" }
    ]
    readonly property var windows: [
        { value: 1, label: "Day" },
        { value: 7, label: "Week" },
        { value: 30, label: "Month" },
        { value: 365, label: "Year" }
    ]
    // Wallpaper Engine's own resolution tags, as the Workshop spells them.
    readonly property var resolutions: [
        { value: "", label: "Any" },
        { value: "1920 x 1080", label: "1080p" },
        { value: "2560 x 1440", label: "1440p" },
        { value: "3840 x 2160", label: "4K" },
        { value: "Ultrawide 3440 x 1440", label: "Ultrawide" }
    ]
    // A few of its genre tags; the Workshop has twenty-five.
    readonly property var genres: ["Anime", "Abstract", "Cyberpunk", "Fantasy", "Game",
        "Landscape", "Nature", "Pixel art", "Relaxing", "Retro", "Sci-Fi"]

    // ---- what came back ----

    property var entries: []
    readonly property int count: root.entries.length
    property int page: 0
    property int pages: 0
    property int total: 0
    readonly property bool searching: search.running
    property string error: ""
    // Something has been asked since the shell started.
    property bool started: false

    // ---- downloads ----

    // id -> { received, size, title }
    property var progress: ({})
    property string downloading: ""
    property var queued: []
    // An item that turned out not to be a video, or failed: id -> message.
    property var refused: ({})
    // steamcmd's session is gone; set by a download, cleared by login().
    property bool needsLogin: false

    // A download finished and its link is in the collection. `applied` when it
    // was asked to become the wallpaper too.
    signal added(string path, bool applied)

    function setQuery(text: string): void {
        if (text === root.query)
            return;
        root.query = text;
        pause.restart();
    }

    // The filters: each one starts the search again from the first page.
    function setSort(value: string): void { root.sort = value; root.refresh(); }
    function setDays(value: int): void { root.days = value; root.refresh(); }
    function setResolution(value: string): void { root.resolution = value; root.refresh(); }
    function setMature(value: bool): void { root.mature = value; root.refresh(); }
    function toggleTag(tag: string): void {
        root.tags = root.tags.includes(tag) ? root.tags.filter(t => t !== tag) : [...root.tags, tag];
        root.refresh();
    }

    // The first page, now.
    function refresh(): void {
        pause.stop();
        root.started = true;
        root.run(1);
    }

    // The next page, appended. Asked for by a theme as its choice nears the end.
    function more(): void {
        if (!search.running && root.page > 0 && root.page < root.pages)
            root.run(root.page + 1);
    }

    function run(page: int): void {
        const command = ["wallpaper-workshop", "search", "--json", "--sort", root.sort,
            "--days", String(root.days), "--page", String(page)];
        if (root.resolution !== "")
            command.push("--tag", root.resolution);
        for (const tag of root.tags)
            command.push("--tag", tag);
        if (root.mature)
            command.push("--mature");
        if (root.query.trim() !== "")
            command.push("--", root.query.trim());

        // A search still running is not interrupted; the newest request
        // waits for it and replaces whatever it brings.
        if (search.running) {
            search.next = command;
            search.nextPage = page;
            return;
        }
        search.page = page;
        search.command = command;
        search.running = true;
    }

    function entryFor(item: var): var {
        return {
            id: item.id,
            name: item.title,
            path: item.path,
            video: true,
            workshop: true,
            thumbUrl: item.preview,
            fullUrl: item.preview,
            previewUrl: "",
            size: item.size,
            rating: item.rating,
            votes: item.votes,
            subscriptions: item.subscriptions,
            downloaded: item.downloaded,
            url: item.url
        };
    }

    // ---- downloading ----

    // `apply` sets it as the wallpaper once it is in.
    // `output`: as WallpaperState.apply's, where it goes once it is down.
    function download(id: string, apply: bool, output: string): void {
        if (root.downloading === id || root.queued.some(q => q.id === id))
            return;
        if (root.downloading !== "") {
            root.queued = [...root.queued, { id: id, apply: apply, output: output ?? "" }];
            return;
        }
        const refused = Object.assign({}, root.refused);
        delete refused[id];
        root.refused = refused;
        root.downloading = id;
        root.setProgress(id, 0, 0, "");
        fetch.apply = apply;
        fetch.finished = false;
        fetch.command = ["wallpaper-workshop", "get", id, "--json",
            ...(apply ? ["--set"] : []), ...(apply && output ? ["--output", output] : [])];
        fetch.running = true;
    }

    // SIGTERM is what the script takes as "cancel": it stops steamcmd and
    // removes the half-downloaded folder.
    function cancel(): void {
        root.queued = [];
        if (fetch.running)
            fetch.signal(15);
    }

    // Deleting a downloaded one again: the folder it came in and its link.
    function remove(path: string): void {
        const id = (path.match(/-(\d{6,20})\.[^.\/]+$/) ?? [])[1];
        if (!id)
            return;
        Quickshell.execDetached(["wallpaper-workshop", "remove", id]);
        root.entries = root.entries.map(e => e.id === id ? Object.assign({}, e, { downloaded: false, path: "" }) : e);
    }

    // steamcmd asks for the password and Steam Guard itself, in a terminal:
    // neither passes through the shell.
    function login(): void {
        root.needsLogin = false;
        Terminal.runAndHold(["wallpaper-workshop", "login"], Quickshell.env("HOME"));
    }

    function setProgress(id: string, received: real, size: real, title: string): void {
        const next = Object.assign({}, root.progress);
        next[id] = { received: received, size: size, title: title || (next[id]?.title ?? "") };
        root.progress = next;
    }

    function ended(id: string): void {
        const next = Object.assign({}, root.progress);
        delete next[id];
        root.progress = next;
        root.downloading = "";
        if (root.queued.length > 0) {
            const [first, ...rest] = root.queued;
            root.queued = rest;
            root.download(first.id, first.apply, first.output ?? "");
        }
    }

    Timer {
        id: pause

        // Long enough not to search on every letter, short enough to feel live.
        interval: 450
        onTriggered: root.refresh()
    }

    Process {
        id: search

        property int page: 1
        property var next: null
        property int nextPage: 1

        stdout: StdioCollector {
            onStreamFinished: {
                let answer = null;
                try {
                    answer = JSON.parse(text);
                } catch (e) {
                    answer = null;
                }
                if (search.next !== null)
                    return;  // a newer search replaces this one
                if (!answer) {
                    root.error = "The Workshop did not answer";
                    return;
                }
                root.error = "";
                const fresh = answer.results.map(item => root.entryFor(item));
                root.entries = search.page === 1 ? fresh : [...root.entries, ...fresh];
                root.page = answer.page;
                root.pages = answer.pages;
                root.total = answer.total;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: if (text.trim() !== "" && search.next === null)
                root.error = text.trim().replace(/^wallpaper-workshop: /, "")
        }
        onExited: {
            if (search.next === null)
                return;
            const command = search.next;
            search.page = search.nextPage;
            search.next = null;
            search.command = command;
            search.running = true;
        }
    }

    Process {
        id: fetch

        property bool apply: false
        property bool finished: false

        stdout: SplitParser {
            splitMarker: "\n"

            onRead: line => {
                let event = null;
                try {
                    event = JSON.parse(line);
                } catch (e) {
                    return;
                }
                if (event.event === "start" || event.event === "progress") {
                    root.setProgress(event.id, event.received ?? 0, event.size ?? 0, event.title ?? "");
                } else if (event.event === "done") {
                    fetch.finished = true;
                    root.entries = root.entries.map(e => e.id === event.id
                        ? Object.assign({}, e, { downloaded: true, path: event.path }) : e);
                    WallpaperLibrary.rescan();
                    root.added(event.path, fetch.apply);
                } else if (event.event === "error") {
                    fetch.finished = true;
                    if (event.reason === "auth")
                        root.needsLogin = true;
                    const refused = Object.assign({}, root.refused);
                    refused[event.id] = event.message;
                    root.refused = refused;
                } else if (event.event === "cancelled") {
                    fetch.finished = true;
                }
            }
        }
        onExited: exitCode => {
            const id = root.downloading;
            if (!fetch.finished && exitCode !== 0) {
                const refused = Object.assign({}, root.refused);
                refused[id] = `wallpaper-workshop exited with ${exitCode}`;
                root.refused = refused;
            }
            root.ended(id);
        }
    }
}
