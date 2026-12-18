// The wallpaper collection: which folder, what counts as a wallpaper, where the
// thumbnails and preview frames of one are, which one is up, and how often it
// rotates. `wallpaper-switch` and `wallpaper-interval` are the writers of
// everything read here. Read through Config.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // ---------------- The wallpaper collection ----------------
    //
    // ONE READER FOR TWO VIEWS. The carousel lists this folder and the
    // settings page counts it, and back when the second view was a grid of its
    // own they each carried their own `~/Pictures/wallpapers`. Pointing the
    // collection somewhere else moved one of them and not the other, which is
    // the worst outcome available: not a setting that fails, a setting that
    // half works.
    //
    // NOT $WALLPAPER_DIR, which `wallpaper-switch` also honours. That
    // variable is a per-invocation override -- run the script once against
    // some other folder -- and a process inherits its environment at launch,
    // so a shell started before it was set would show a folder nothing else
    // on the desktop agrees with.
    readonly property string wallpaperDirDefault: `${Quickshell.env("HOME")}/Pictures/wallpapers`

    property string wallpaperDir: root.wallpaperDirDefault

    FileView {
        id: wallpaperDirFile

        path: `${Paths.stateDir}/wallpaper-dir`
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            const value = (text() || "").trim();
            root.wallpaperDir = value !== "" ? value : root.wallpaperDirDefault;
        }
    }

    // WHICH ONE IS UP. wallpaper-switch writes this file and every view that
    // marks the current wallpaper reads it, through here, so there is one
    // spelling of the path on this side. It was four, and one of them followed
    // $XDG_CACHE_HOME while the other three and the script did not.
    readonly property string wallpaperCurrentPath: `${Paths.cacheDir}/wallpaper-current`
    // What each monitor shows, when they differ: wallpaper-switch's OUTPUTS_FILE.
    readonly property string wallpaperOutputsPath: `${Paths.cacheDir}/wallpaper-outputs.json`

    // ---------------- What a wallpaper can be ----------------
    //
    // Here for the same reason wallpaperDir is: the two views each had their
    // own copy of five extensions, so adding videos would have been two lists
    // to keep in step and one of them eventually not being.
    //
    // The stills include gif on purpose. awww animates a GIF by itself, so it
    // is a moving wallpaper that still goes down the image path and keeps the
    // transitions; only real video needs the other backend.
    //
    // The remaining copy of this list is in wallpaper-switch, which cannot ask
    // a running shell what it accepts. Change one, change the other;
    // tests/state-defaults.py fails until you do.
    readonly property var wallpaperStillExtensions: ["jpg", "jpeg", "png", "webp", "bmp", "gif"]
    readonly property var wallpaperVideoExtensions: ["mp4", "webm", "mkv"]

    // Ready to hand to a FolderListModel.
    readonly property var wallpaperNameFilters: [...root.wallpaperStillExtensions, ...root.wallpaperVideoExtensions].map(e => `*.${e}`)

    function isWallpaperVideo(path: string): bool {
        const dot = path.lastIndexOf(".");
        if (dot < 0)
            return false;

        return root.wallpaperVideoExtensions.includes(path.slice(dot + 1).toLowerCase());
    }

    // What to point an Image at for a given wallpaper, which is NEVER the
    // wallpaper itself.
    //
    // A VIDEO HAS NOTHING AN IMAGE CAN DECODE, so wallpaper-switch extracts a
    // frame per video and this reproduces the name it files it under: the
    // source path with its slashes flattened, which is what keeps two
    // `loop.mp4` in different subfolders apart.
    //
    // A STILL IS SKIPPED FOR A DIFFERENT REASON, and it is the one that costs.
    // The collection is 4K and about half of it is PNG, which has no scaled
    // decoding: asked for a card-sized thumbnail of one, Qt decodes all 8.3
    // million pixels and throws most of them away -- measured at 170 to 220 ms
    // and some 35 MB, every time a card slides into the carousel's fan. The
    // script keeps a 960 px JPEG of each one, which is about 5 ms.
    //
    // THE FILE MAY NOT BE THERE YET, on a collection the script has not been
    // over. The caller is expected to fall back to the wallpaper itself when
    // the Image reports an error -- see the carousel -- because a missing
    // thumbnail should be slow, not blank.
    function wallpaperThumb(path: string): string {
        const flat = path.replace(/^\//, "").replace(/\//g, "_");

        if (root.isWallpaperVideo(path))
            return `${Paths.cacheDir}/wallpaper-frames/${flat}.png`;

        return `${Paths.cacheDir}/wallpaper-thumbs/${flat}.jpg`;
    }

    // The wallpaper itself as a URL, for that fallback. Encoded segment by
    // segment for the reason the two below are.
    function wallpaperFullUrl(path: string): string {
        return `file://${path.split("/").map(encodeURIComponent).join("/")}`;
    }

    // The same thing as a URL, which is what an Image actually wants.
    //
    // Encoded segment by segment rather than pasted behind `file://`. These
    // names come off the internet -- "sunset (4k) #2.mp4" is an ordinary thing
    // to download -- and a raw `#` in a URL starts a fragment, so the Image
    // would look for a file whose name stops at the hash. Splitting on the
    // separator first is what keeps the slashes as slashes.
    function wallpaperThumbUrl(path: string): string {
        return `file://${root.wallpaperThumb(path).split("/").map(encodeURIComponent).join("/")}`;
    }

    // ---------------- The preview frames of a video ----------------
    //
    // WHAT THE CAROUSEL ACTUALLY SHOWS ON EVERY CARD THAT IS ON SCREEN: a run
    // of numbered JPEGs that it flips through on a timer, 001.jpg upwards,
    // built by wallpaper-switch beside the still frames.
    //
    // NOT A VIDEO, AND NOT BECAUSE OF THE DECODING. This cache used to hold a
    // 960x540 clip per wallpaper and the carousel played it with a QtMultimedia
    // MediaPlayer. Measured on this machine -- an RTX 5070, where
    // qt6-multimedia-ffmpeg decodes through NVDEC -- a player costs the same
    // whatever you feed it: 9.8% of a core for a 960x540 24 fps clip and 9.9%
    // for a 480x270 15 fps one. The bill is a CUDA context, not pixels, and
    // BUILDING or DESTROYING one costs 250 to 466 ms with a third of that on
    // the GUI thread. Stepping through the fan did exactly that, once per step.
    // Flipping an Image through JPEGs costs the same at rest and nothing at all
    // to start or stop. The carousel's own header carries the full table.
    //
    // A DIRECTORY, so the frames of one wallpaper are one thing to sweep and
    // one thing to publish atomically. Named the way the still frame is -- the
    // source path with its slashes flattened -- which is what keeps two
    // `loop.mp4` in different subfolders apart. This reproduces the name rather
    // than asking the script, for the reason the thumb path already does: a
    // running shell cannot ask a script where it filed something without
    // spawning it.
    //
    // HOW MANY FRAMES IS NOT STATED HERE, deliberately. It depends on the
    // video -- a clip shorter than WALLPAPER_PREVIEW_SECONDS yields fewer --
    // and on knobs that live in the script and can be overridden per run. A
    // constant in this file would be a second place for that number to be, and
    // the two would disagree the first time anyone touched either. The carousel
    // finds the end by asking for one frame past the last one that loaded; see
    // its `frameCount` there.
    //
    // NOT DEFINED FOR A STILL. A caller with an image has nothing to animate,
    // and an empty string is the answer that makes that obvious at the call
    // site instead of handing back a path that will never exist.
    function wallpaperPreview(path: string): string {
        if (!root.isWallpaperVideo(path))
            return "";

        return `${Paths.cacheDir}/wallpaper-previews/${path.replace(/^\//, "").replace(/\//g, "_")}`;
    }

    // The same thing as a URL, encoded segment by segment. See the note on
    // wallpaperThumbUrl: "(live)-persona3.mp4" is a real name in this
    // collection and a raw "#" in one of them would cut the URL short.
    function wallpaperPreviewUrl(path: string): string {
        const preview = root.wallpaperPreview(path);
        if (preview === "")
            return "";

        return `file://${preview.split("/").map(encodeURIComponent).join("/")}`;
    }

    // HOW FAST THE CAROUSEL FLIPS THROUGH THEM, and the one number about this
    // cache that this file does have to state. It has to match
    // WALLPAPER_PREVIEW_FPS in wallpaper-switch, which is where the frames are
    // built and where the reasoning for 15 lives -- change one, change the
    // other. Unlike the frame count, a disagreement here is harmless: the loop
    // plays fast or slow and nothing else goes wrong, which is the whole reason
    // this one is allowed to be written down twice and the count is not.
    readonly property int wallpaperPreviewFps: 15

    // One frame inside that directory, given the directory's URL and a
    // 1-based frame number.
    //
    // TAKES THE URL AND NOT THE WALLPAPER PATH, which is the whole point of the
    // signature: this is called fifteen times a second while a card is playing,
    // and re-deriving and re-encoding the directory every time would be that
    // work fifteen times a second for an answer that never changes. The frame
    // number is digits, so nothing here needs encoding and the two can simply
    // be pasted together.
    //
    // Padded to three, which is `%03d` on the ffmpeg side. padStart leaves
    // anything longer alone, so a sequence past 999 frames still lines up.
    function wallpaperPreviewFrameUrl(dirUrl: string, frame: int): string {
        if (dirUrl === "")
            return "";

        return `${dirUrl}/${String(frame).padStart(3, "0")}.jpg`;
    }

    // Those files have to exist before anything asks for one, and the views
    // cannot each run the extraction: they would race over the same output
    // files the first time a folder is opened. So it runs once, here, and the
    // views ask for it rather than doing it.
    //
    // Cheap to repeat -- the script skips any wallpaper whose cached files are
    // already newer than it is -- which is what makes calling it on every
    // change acceptable rather than something that needs to be smart.
    property int wallpaperThumbsRevision: 0

    Process {
        id: wallpaperThumbsProcess

        // Builds ALL THREE caches in one pass -- a thumbnail for every
        // wallpaper, plus a still frame and a run of preview frames for every
        // video -- because they are named after the same file and go stale
        // together. See the mode's own note in the script.
        command: ["wallpaper-switch", "thumbs"]

        // The bump is what tells the views to look again. Until ffmpeg has
        // finished, a video's thumbnail and its preview frames do not exist,
        // and an Image pointed at a missing file does not retry on its own.
        onExited: root.wallpaperThumbsRevision++
    }

    // ON THE CONTENTS CHANGING, not only on the folder moving. That was the
    // first version and it left a video added to the collection showing an
    // empty rectangle for the rest of the session: the shell had already run
    // the extraction at startup, the file arrived afterwards, the Image asked
    // for a frame that did not exist yet, and nothing ever asked again.
    //
    // Guarded because both views call it and they see the same new file at
    // roughly the same moment. Re-entering a running extraction would restart
    // it and lose the work it had already done.
    function refreshWallpaperThumbs(): void {
        if (!wallpaperThumbsProcess.running)
            wallpaperThumbsProcess.running = true;
    }

    onWallpaperDirChanged: root.refreshWallpaperThumbs()

    Component.onCompleted: root.refreshWallpaperThumbs()

    // ---------------- How often the wallpaper rotates ----------------
    //
    // In MINUTES, and the file is written by `wallpaper-interval`, which owns
    // the systemd drop-in that actually changes the timer. Same shape as
    // everything else here: a flat file one script writes and this reads, so
    // a value set from a terminal moves the row in the settings window.
    //
    // The default repeats the one in wallpaper-rotate.timer. Two copies of a
    // number is a cost, and the alternative is worse -- parsing a systemd unit
    // from QML to find out what the shell should draw before the script has
    // ever run.
    readonly property int wallpaperIntervalDefault: 30

    property int wallpaperInterval: root.wallpaperIntervalDefault

    function setWallpaperInterval(minutes: int): void {
        root.wallpaperInterval = minutes;
        intervalPushTimer.restart();
    }

    Timer {
        id: intervalPushTimer

        // Longer than the 150ms the other steppers use: this one ends in a
        // systemd daemon-reload, which is heavier than writing a number to a
        // file, and nobody holds this stepper down looking for a specific
        // value the way they do with the opacity.
        interval: 300
        onTriggered: Quickshell.execDetached(["wallpaper-interval", String(root.wallpaperInterval)])
    }

    FileView {
        id: intervalFile

        path: `${Paths.stateDir}/wallpaper-interval`
        watchChanges: true
        // Absent until the interval has been changed once, which is the normal
        // state: the timer's own value is in force and the default above says
        // so.
        printErrors: false

        onFileChanged: reload()
        onLoaded: {
            if (intervalPushTimer.running)
                return;

            const parsed = parseInt(intervalFile.text());
            if (!isNaN(parsed) && parsed >= 5 && parsed <= 10080)
                root.wallpaperInterval = parsed;
        }
        onLoadFailed: root.wallpaperInterval = root.wallpaperIntervalDefault
    }
}
