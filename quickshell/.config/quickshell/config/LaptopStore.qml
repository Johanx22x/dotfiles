// The battery and backlight switches: ~/.local/state/laptop-modules, which the
// `laptop-modules` script writes. Read through Config, like every store here.

pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // ---------------- Is this a laptop ----------------
    //
    // ONE ANSWER, GIVEN ONCE PER MACHINE, and the only setting that
    // is about hardware rather than taste. These dotfiles are shared between a
    // desktop and a laptop, and the two things that differ most are a battery
    // and a backlight -- so install.sh asks, `laptop-modules` writes the
    // answer, and the two widgets read it here.
    //
    // OFF WHEN THE FILE IS ABSENT, which is every machine that has never been
    // asked. A bar that grows a battery indicator on a desktop is worse than
    // one that never had it: the number would be wrong and there would be
    // nothing to check it against.
    //
    // It is not the only gate. Both widgets ALSO hide themselves when the
    // hardware is not reported -- see their headers. This flag is the
    // intention; that is the check that the intention is possible.
    // TWO KEYS, because they are two widgets in two places and somebody may
    // want one without the other. install.sh sets both together -- at that
    // moment it is asking one question -- and the settings window then treats
    // them apart, which is what the rows in it are for.
    property bool laptopBattery: false
    property bool laptopBrightness: false

    function setLaptopModule(key: string, on: bool): void {
        if (key === "battery")
            root.laptopBattery = on;
        else
            root.laptopBrightness = on;

        Quickshell.execDetached(["laptop-modules", key, on ? "on" : "off"]);
    }

    FileView {
        id: laptopFile

        path: `${Paths.stateDir}/laptop-modules`
        watchChanges: true
        printErrors: false

        onFileChanged: reload()
        onLoaded: root.adoptLaptopModules()
        onLoadFailed: {
            root.laptopBattery = false;
            root.laptopBrightness = false;
        }
    }

    // Tab-separated, one key per line, the same shape desktop-tweaks uses.
    function adoptLaptopModules(): void {
        const parsed = ({});

        for (const line of (laptopFile.text() || "").split("\n")) {
            const at = line.indexOf("\t");
            if (at < 0)
                continue;
            parsed[line.slice(0, at)] = line.slice(at + 1).trim();
        }

        root.laptopBattery = parsed["battery"] === "1";
        root.laptopBrightness = parsed["brightness"] === "1";
    }
}
