// The latest clips the replay buffer saved, newest first, each with a
// thumbnail once one exists.
//
// THE FOLDER IS WATCHED, NOT POLLED, and only while a widget shows it. The
// folder is ReplayState's, so a clip saved from the bar or a key appears here
// the moment gpu-screen-recorder writes it, and a setting that moves the
// clips moves this with them. With no widget holding it the model points at
// nothing and nothing is watched at all.
//
// ONLY gpu-screen-recorder'S OWN NAMES ARE LISTED, Replay_<date>_<time>, in
// either container the recording page offers. A replay folder somebody also
// keeps other videos in still shows replays, and a clip from before a switch
// to mkv does not vanish because the setting changed.
//
// THUMBNAILS ARE THE FREEDESKTOP ONES, in ~/.cache/thumbnails, named by the
// md5 of the clip's file:// URI. A file manager or a player that already made
// one for a clip is reused, and one made here is reused by them. x-large
// (512 px) is what is made, because the large widget draws its newest clip
// at about twice the size of the 256 px "large" bucket; an existing "large"
// one is accepted all the same, since a slightly soft picture now beats a
// video decode. A clip is never rewritten after gpu-screen-recorder saves it,
// so the spec's mtime check is not made: a thumbnail found is a thumbnail
// kept.
//
// ONE DECODE AT A TIME, and only for the clips a widget can show. A replay is
// a 300 MB file; asking for four at once is four ffmpeg seeks fighting for
// the same disk.

pragma Singleton

import Quickshell
import Quickshell.Io
import Qt.labs.folderlistmodel
import QtQuick
import qs
import qs.modules.recorder

Singleton {
    id: root

    // As many as the largest widget draws.
    readonly property int shown: 4

    readonly property string directory: ReplayState.directory
    readonly property string cache: `${Quickshell.env("XDG_CACHE_HOME") || `${Quickshell.env("HOME")}/.cache`}/thumbnails`

    // The newest clips: path, name, time (ms since the epoch) and thumb, the
    // file:// URL of a thumbnail or "" while there is none.
    readonly property var clips: root.found.map(clip => ({
        path: clip.path, name: clip.name, time: clip.time, thumb: root.thumbs[clip.path] ?? ""
    }))
    readonly property int count: files.status === FolderListModel.Ready ? files.count : 0
    readonly property bool ready: files.status === FolderListModel.Ready

    property var found: []
    // Path -> thumbnail URL, for the clips whose thumbnail is known to exist.
    property var thumbs: ({})
    // Clips ffmpegthumbnailer could not read this session. Not retried until
    // the shell restarts: a broken file stays broken.
    property var failed: ({})

    property int watchers: 0

    function watch(): void {
        root.watchers++;
        // A folder that did not exist when the model last looked is never
        // looked at again; pointing the model away and back reads it afresh.
        files.folder = "";
        files.folder = root.url(root.directory);
    }

    // The recording page can move the clips while a widget shows them.
    onDirectoryChanged: {
        if (root.watchers > 0)
            files.folder = root.url(root.directory);
    }

    function unwatch(): void {
        root.watchers = Math.max(0, root.watchers - 1);
        if (root.watchers === 0)
            files.folder = "";
    }

    // Only a clip of this folder, by its absolute path.
    function open(path: string): void {
        if (path.startsWith(`${root.directory}/`))
            Quickshell.execDetached(["xdg-open", path]);
    }

    // "22:24" today, "Yesterday", the weekday within the week, then the date.
    function when(time: double, now: date): string {
        const then = new Date(time);
        const day = new Date(now.getFullYear(), now.getMonth(), now.getDate()).getTime();
        const start = new Date(then.getFullYear(), then.getMonth(), then.getDate()).getTime();
        const days = Math.round((day - start) / 86400000);
        if (days <= 0)
            return Qt.formatDateTime(then, Config.use24Hour ? "HH:mm" : "h:mm AP");
        if (days === 1)
            return "Yesterday";
        if (days < 7)
            return Qt.formatDateTime(then, "ddd");
        return Qt.formatDateTime(then, "MMM d");
    }

    function url(path: string): string {
        return `file://${path.split("/").map(encodeURIComponent).join("/")}`;
    }

    // The moment in the name is when the clip was saved, to the second and in
    // local time. The file's mtime says the same unless the file was copied.
    function stamp(name: string, modified: date): double {
        const m = /^Replay_(\d{4})-(\d{2})-(\d{2})_(\d{2})-(\d{2})-(\d{2})\./.exec(name);
        if (!m)
            return modified.getTime();
        return new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]).getTime();
    }

    function thumbnail(path: string, size: string): string {
        return `${root.cache}/${size}/${Qt.md5(root.url(path))}.png`;
    }

    FolderListModel {
        id: files

        folder: ""
        nameFilters: ["Replay_*.mp4", "Replay_*.mkv"]
        showDirs: false
        showDotAndDotDot: false
        sortField: FolderListModel.Time

        // On the status and not the count: a clip renamed or swapped for
        // another leaves the count where it was.
        onStatusChanged: {
            if (files.status === FolderListModel.Ready)
                root.rebuild();
        }
    }

    function rebuild(): void {
        if (root.watchers === 0)
            return;
        const next = [];
        for (let i = 0; i < Math.min(files.count, root.shown); i++) {
            const name = files.get(i, "fileName");
            next.push({ path: files.get(i, "filePath"), name: name, time: root.stamp(name, files.get(i, "fileModified")) });
        }
        if (next.length === root.found.length && next.every((clip, i) => clip.path === root.found[i].path))
            return;
        root.found = next;
        root.look();
    }

    // ---------------- Thumbnails ------------------------------------------

    // Which of the shown clips already have one: a single ls over both
    // buckets, whose stdout is the files that exist. Its complaints about the
    // ones that do not go to stderr, which nothing reads.
    function look(): void {
        const wanted = root.found.filter(clip => !(clip.path in root.thumbs));
        if (wanted.length === 0 || probe.running)
            return;
        probe.paths = wanted.map(clip => clip.path);
        probe.command = ["ls", "-1", "-d", "--"].concat(...wanted.map(clip => [root.thumbnail(clip.path, "x-large"), root.thumbnail(clip.path, "large")]));
        probe.running = true;
    }

    Process {
        id: probe

        property var paths: []

        stdout: StdioCollector {
            onStreamFinished: {
                const there = new Set(text.split("\n").filter(line => line !== ""));
                const next = Object.assign({}, root.thumbs);
                for (const path of probe.paths) {
                    const big = root.thumbnail(path, "x-large");
                    const small = root.thumbnail(path, "large");
                    if (there.has(big))
                        next[path] = root.url(big);
                    else if (there.has(small))
                        next[path] = root.url(small);
                }
                root.thumbs = next;
                root.make();
            }
        }
    }

    // The next shown clip with no thumbnail, newest first, or nothing.
    function make(): void {
        if (maker.running || mover.running)
            return;
        const clip = root.found.find(clip => !(clip.path in root.thumbs) && !(clip.path in root.failed));
        if (!clip)
            return;
        maker.path = clip.path;
        maker.out = root.thumbnail(clip.path, "x-large");
        // Written beside the real name and moved into place, as the spec asks:
        // a reader never sees half a PNG.
        maker.part = `${maker.out}.${Math.floor(Math.random() * 1e9)}.part`;
        maker.command = ["ffmpegthumbnailer", "-i", clip.path, "-o", maker.part, "-s", "512", "-c", "png", "-P", "file"];
        bucket.running = true;
    }

    // The bucket, made the way the spec says, before the first thumbnail.
    Process {
        id: bucket

        command: ["mkdir", "-p", "-m", "700", "--", `${root.cache}/x-large`]
        onExited: maker.running = true
    }

    // -P file: a clip is a local file, and an MP4 that names some other
    // protocol inside it is not followed there.
    Process {
        id: maker

        property string path: ""
        property string out: ""
        property string part: ""

        onExited: code => {
            if (code === 0) {
                mover.command = ["mv", "-f", "--", maker.part, maker.out];
                mover.running = true;
                return;
            }
            const next = Object.assign({}, root.failed);
            next[maker.path] = true;
            root.failed = next;
            remover.command = ["rm", "-f", "--", maker.part];
            remover.running = true;
            root.make();
        }
    }

    Process {
        id: mover

        onExited: code => {
            if (code === 0) {
                const next = Object.assign({}, root.thumbs);
                next[maker.path] = root.url(maker.out);
                root.thumbs = next;
            } else {
                const next = Object.assign({}, root.failed);
                next[maker.path] = true;
                root.failed = next;
            }
            root.make();
        }
    }

    Process {
        id: remover
    }
}
