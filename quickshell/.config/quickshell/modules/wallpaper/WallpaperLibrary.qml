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

    // [{ name, path, video, thumbUrl, previewUrl, fullUrl }], by name. `fullUrl` is
    // empty for a video, which an Image cannot draw; `previewUrl` is empty for a
    // still.
    property var entries: []
    readonly property int count: root.entries.length

    // The path as `wallpaper-switch` last wrote it, or "" before the first one.
    readonly property string currentPath: stateFile.text().trim()
    readonly property int currentIndex:
        root.entries.findIndex(entry => entry.path === root.currentPath)

    readonly property string currentName: root.currentPath.split("/").pop().replace(/\.[^.]+$/, "")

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

    // The list is only replaced when it says something different. The folder is
    // announced again for changes that are not one, and every replacement throws
    // away the pictures a picker has already loaded.
    function rebuild(): void {
        const next = [];
        for (let i = 0; i < files.count; i++) {
            const path = files.get(i, "filePath");
            const video = Config.isWallpaperVideo(path);
            next.push({
                name: files.get(i, "fileName").replace(/\.[^.]+$/, ""),
                path: path,
                video: video,
                thumbUrl: Config.wallpaperThumbUrl(path),
                previewUrl: Config.wallpaperPreviewUrl(path),
                fullUrl: video ? "" : Config.wallpaperFullUrl(path)
            });
        }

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
            if (WallpaperState.isOpen)
                Config.refreshWallpaperThumbs();
        }
    }
}
