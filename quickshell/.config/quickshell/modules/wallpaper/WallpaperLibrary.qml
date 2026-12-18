// The wallpaper collection: what is in the folder, and which one is applied.
//
// Every theme's picker and the settings page read it from here. `wallpaper-switch`
// is what changes either, and this only watches the results of that.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import Qt.labs.folderlistmodel
import qs

Singleton {
    id: root

    // [{ name, path, video, workshop, thumbUrl, previewUrl, fullUrl }], by name,
    // the collection first and what came from the Workshop after it.
    // `fullUrl` is empty for a video, which an Image cannot draw; `previewUrl` is
    // empty for a still. `workshop` marks what wallpaper-workshop downloaded.
    property var entries: []
    readonly property int count: root.entries.length

    // The path as `wallpaper-switch` last wrote it, or "" before the first one.
    readonly property string currentPath: stateFile.text().trim()
    readonly property int currentIndex:
        root.entries.findIndex(entry => entry.path === root.currentPath)

    readonly property string currentName: root.currentPath.split("/").pop().replace(/\.[^.]+$/, "")

    // EACH MONITOR CAN HAVE ITS OWN. currentPath is the primary monitor's, the
    // one the colours come from; the others are here, by connector name, as
    // wallpaper-switch last wrote them. A monitor it has not written shows the
    // primary's.
    readonly property var outputs: {
        try {
            return JSON.parse(outputsFile.text() || "{}").outputs ?? {};
        } catch (e) {
            return {};
        }
    }
    // Do the monitors show different wallpapers right now?
    readonly property bool split: Screens.all.some(screen => root.pathFor(screen.name) !== root.currentPath)

    function pathFor(output: string): string {
        return root.outputs[output] ?? root.currentPath;
    }

    function nameOf(path: string): string {
        return path.split("/").pop().replace(/\.[^.]+$/, "");
    }

    // The script takes the colours from the shell's main monitor, so both
    // sides agree on which one that is.
    readonly property string primaryName: Screens.mainName
    onPrimaryNameChanged: root.recordPrimary()
    function recordPrimary(): void {
        if (root.primaryName !== "")
            Quickshell.execDetached(["wallpaper-switch", "primary", root.primaryName]);
    }

    // The folder as somebody would write it.
    readonly property string folderLabel: {
        const home = Quickshell.env("HOME");
        const folder = Config.wallpaperDir;
        return folder === home || folder.startsWith(`${home}/`)
            ? `~${folder.slice(home.length)}` : folder;
    }

    FileView {
        id: stateFile

        path: Config.wallpaperCurrentPath
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
    }

    FileView {
        id: outputsFile

        path: Config.wallpaperOutputsPath
        watchChanges: true
        onFileChanged: reload()
        printErrors: false
    }

    FolderListModel {
        id: files

        folder: `file://${Config.wallpaperDir}`
        nameFilters: Config.wallpaperNameFilters
        showDirs: false
        sortField: FolderListModel.Name

        // ON THE STATUS AND NOT ON THE COUNT: renaming a file or swapping one for
        // another leaves the count where it was, and the list would go on offering
        // a path that is gone.
        onStatusChanged: {
            if (files.status === FolderListModel.Ready)
                root.rebuild();
        }
    }

    // THE WORKSHOP FOLDER IS READ TOO, and it is the only folder below the
    // collection that is: wallpaper-workshop links what it downloads into
    // <collection>/workshop/, and a FolderListModel reads one level. Not a
    // recursive scan -- the collection's own subfolders have never been part of
    // the carousel, and a folder somebody keeps beside it must not start showing
    // up because this one was added.
    FolderListModel {
        id: workshopFiles

        folder: `file://${Config.wallpaperDir}/workshop`
        nameFilters: Config.wallpaperNameFilters
        showDirs: false
        sortField: FolderListModel.Name

        onStatusChanged: {
            if (workshopFiles.status === FolderListModel.Ready)
                root.rebuild();
        }
    }

    // A folder that did not exist when the model was made is never looked at
    // again, and workshop/ only exists after the first download. Pointing the
    // model away and back makes it read the folder afresh.
    function rescan(): void {
        workshopFiles.folder = "";
        workshopFiles.folder = `file://${Config.wallpaperDir}/workshop`;
    }

    function entry(path: string, fileName: string, workshop: bool): var {
        const video = Config.isWallpaperVideo(path);
        return {
            name: fileName.replace(/\.[^.]+$/, ""),
            path: path,
            video: video,
            workshop: workshop,
            thumbUrl: Config.wallpaperThumbUrl(path),
            previewUrl: Config.wallpaperPreviewUrl(path),
            fullUrl: video ? "" : Config.wallpaperFullUrl(path)
        };
    }

    // The list is only replaced when it says something different. The folder is
    // announced again for changes that are not one, and every replacement throws
    // away the pictures a picker has already loaded.
    function rebuild(): void {
        const next = [];
        for (let i = 0; i < files.count; i++)
            next.push(root.entry(files.get(i, "filePath"), files.get(i, "fileName"), false));
        if (workshopFiles.status === FolderListModel.Ready)
            for (let i = 0; i < workshopFiles.count; i++)
                next.push(root.entry(workshopFiles.get(i, "filePath"), workshopFiles.get(i, "fileName"), true));

        if (next.length === root.count && next.every((entry, i) => entry.path === root.entries[i].path))
            return;
        root.entries = next;
        Config.refreshWallpaperThumbs();
    }

    // Opening a picker is when a thumbnail that was still being made last time is
    // worth asking for again.
    Connections {
        target: WallpaperState

        function onIsOpenChanged(): void {
            if (!WallpaperState.isOpen)
                return;
            Config.refreshWallpaperThumbs();
            if (workshopFiles.status !== FolderListModel.Ready)
                root.rescan();
        }
    }
}
