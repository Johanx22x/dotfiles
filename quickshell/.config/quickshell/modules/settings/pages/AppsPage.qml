// Which program opens what.
//
// SEVEN ROLES AND NOT FORTY MIME TYPES. Nobody wants to set the handler for
// image/webp; they want "the thing that opens pictures", which is nine types
// that have to move together. A viewer chosen for PNG and not for JPEG is
// worse than not choosing at all, because it looks like it took. The grouping
// lives in the `default-apps` script so a terminal gets it too.
//
// NOTHING IS STORED HERE. The answer is ~/.config/mimeapps.list, written by
// xdg-mime, read by every application on the machine. This page is a view of
// it -- change a default from a terminal and this shows the new one the next
// time it is opened.
//
// THE LIST OF CANDIDATES IS gio's, not a walk of /usr/share/applications.
// That walk would reimplement, badly, something gio already does correctly:
// the per-user directory, the desktop-specific overrides, and the difference
// between an application that declares a type and one that merely opens it.
//
// NO TERMINAL ROW, which is the one people look for. There is no MIME type
// for it -- the terminal is named in hyprland.lua, a tracked file with a
// thousand lines of prose in it that this window must not rewrite. Same
// boundary desktop-tweak's header draws.

pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Io
import QtQuick
import qs
import qs.modules.settings.model

Page {
    id: root

    title: "Apps"
    glyph: Icons.apps
    keywords: ["default", "defaults", "apps", "applications", "open with",
        "browser", "file manager", "viewer", "player", "pdf", "editor",
        "mime", "handler"]

    // The label is what this role is CALLED to a person, and the glyph is the
    // kind of thing it opens rather than the program that opens it -- the
    // program is the part that changes.
    readonly property var roles: [
        { key: "browser", label: "Web pages",  glyph: Icons.wifi },
        { key: "files",   label: "Folders",    glyph: Icons.windowTiles },
        { key: "image",   label: "Pictures",   glyph: Icons.image },
        { key: "video",   label: "Video",      glyph: Icons.display },
        { key: "audio",   label: "Music",      glyph: Icons.music },
        { key: "pdf",     label: "PDFs",       glyph: Icons.clipboard },
        { key: "text",    label: "Plain text", glyph: Icons.textSize }
    ]

    // role -> desktop id, as the script last reported it.
    property var handlers: ({})

    // AT PAGE LEVEL, keyed by role, for the reason the network page gives
    // about its password field: the rows are a Repeater over an array that is
    // rebuilt whenever the handlers change, which destroys every delegate.
    // An expansion held inside one would close itself the moment it was used.
    property string expandedRole: ""
    property var candidates: []
    property bool loadingCandidates: false

    function displayName(desktopId: string): string {
        if (!desktopId || desktopId === "-")
            return "";

        // byId wants the id WITHOUT the suffix; the script and gio both speak
        // in full filenames.
        const entry = DesktopEntries.byId(desktopId.replace(/\.desktop$/, ""));
        if (entry?.name)
            return entry.name;

        // No entry is not an error worth hiding: a handler can name a .desktop
        // that has since been uninstalled, and seeing the filename is how
        // somebody works out why nothing opens.
        return desktopId.replace(/\.desktop$/, "");
    }

    function open(role: string): void {
        if (root.expandedRole === role) {
            root.expandedRole = "";
            return;
        }

        root.expandedRole = role;
        root.candidates = [];
        root.loadingCandidates = true;
        candidateQuery.command = ["default-apps", "candidates", role];
        candidateQuery.running = true;
    }

    // Asked when the page is looked at rather than once at startup: every page
    // in this window is built and kept alive, and mimeapps.list can have been
    // changed from a terminal since the last visit.
    onOnScreenChanged: {
        if (root.onScreen && !handlerQuery.running)
            handlerQuery.running = true;
    }

    Process {
        id: handlerQuery

        command: ["default-apps", "show"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = ({});

                for (const line of (text || "").split("\n")) {
                    const at = line.indexOf("\t");
                    if (at < 0)
                        continue;
                    parsed[line.slice(0, at)] = line.slice(at + 1);
                }

                root.handlers = parsed;
            }
        }
    }

    Process {
        id: candidateQuery

        stdout: StdioCollector {
            onStreamFinished: {
                root.candidates = (text || "").split("\n").filter(line => line.trim() !== "");
                root.loadingCandidates = false;
            }
        }
    }

    Process {
        id: setter

        // Re-read rather than assumed: xdg-mime can decline, and a page that
        // painted the new value on click would be reporting its own intention
        // back to itself.
        onExited: handlerQuery.running = true
    }

    Section {
        glyph: Icons.apps
        title: "Opens with"

        Repeat {
            model: root.roles
            key: "key"

            Group {
                id: role

                required property var modelData

                readonly property string handler: root.handlers[role.modelData.key] ?? ""

                glyph: role.modelData.glyph
                label: role.modelData.label
                detail: root.displayName(role.handler) || "Nothing"

                collapsible: true
                expanded: root.expandedRole === role.modelData.key
                onToggled: root.open(role.modelData.key)

                Note {
                    visible: root.loadingCandidates || root.candidates.length === 0
                    tone: "muted"
                    text: root.loadingCandidates
                        ? "Looking…"
                        : "Nothing installed declares that it opens these."
                }

                Repeat {
                    // Empty while it is closed, so seven roles are not seven lists.
                    model: role.expanded ? root.candidates : []

                    ListRow {
                        id: candidate

                        required property string modelData

                        compact: true
                        label: root.displayName(candidate.modelData)
                        selected: candidate.modelData === role.handler

                        onChosen: {
                            setter.command = ["default-apps", "set",
                                role.modelData.key, candidate.modelData];
                            setter.running = true;
                            root.expandedRole = "";
                        }
                    }
                }
            }
        }
    }
}
