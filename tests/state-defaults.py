#!/usr/bin/env python3
"""Check that the shell and the scripts agree on what an unset setting is.

A setting another program reads too lives in a file under ~/.local/state that
one script writes. On a machine where nobody has touched it there is no file,
and then the script answers with its default and the shell with ITS default,
written down again in QML. When the two drift nothing fails: the settings
window shows one number, the desktop does another, and the first click on a
stepper jumps from a value that was never in force.

THE SCRIPTS ARE ASKED, NOT READ. Each one is run in an empty home and prints
what it would use, so this holds however the script arrives at the answer. The
QML side is read as text, because asking it means starting a compositor and
tests/shell-load.sh is the only check that should need one.

Beside the defaults are the few other values written on both sides: which
extensions are a wallpaper, how fast a preview plays, and the rotation interval
in the systemd unit.

A value this cannot find is a failure, never a skip. A check that reads nothing
and passes is the one thing worse than no check.

Run it from anywhere:  tests/state-defaults.py
"""

from __future__ import annotations

import os
import re
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
BIN = REPO / "bin/.local/bin"
SHELL = REPO / "quickshell/.config/quickshell"
TIMER = REPO / "systemd/.config/systemd/user/wallpaper-rotate.timer"

problems: list[str] = []
compared = 0


def ask(home: str, *command: str) -> list[str]:
    """What a script prints in a home where nothing was ever set."""
    result = subprocess.run(
        [str(BIN / command[0]), *command[1:]],
        # Nothing inherited: an XDG_STATE_HOME from the desktop this runs on
        # would have the script read somebody's real settings back.
        env={"HOME": home, "XDG_RUNTIME_DIR": home, "LANG": "C.UTF-8",
             "DBUS_SESSION_BUS_ADDRESS": f"unix:path={home}/no-bus",
             "PATH": os.environ.get("PATH", "/usr/bin")},
        capture_output=True, text=True, timeout=30, check=False)
    if result.returncode != 0:
        problems.append(f"`{' '.join(command)}` exited {result.returncode}: "
                        f"{result.stderr.strip()[:200]}")
        return []
    return result.stdout.splitlines()


def find(path: Path, pattern: str) -> str | None:
    """The one match of `pattern` in a file, or None and a problem."""
    where = path.relative_to(REPO)
    if not path.is_file():
        problems.append(f"{where} is missing")
        return None
    matches = re.findall(pattern, path.read_text(), re.MULTILINE)
    if len(matches) != 1:
        problems.append(f"{where}: expected one match of /{pattern}/, "
                        f"found {len(matches)}")
        return None
    return matches[0]


def same(what: str, script: str | None, shell: str | None) -> None:
    global compared
    if script is None or shell is None:
        problems.append(f"{what}: one side gave no answer")
        return
    compared += 1
    if script != shell:
        problems.append(f"{what}: the script says {script!r} "
                        f"and the other side says {shell!r}")


def first(lines: list[str], index: int = 0) -> str | None:
    return lines[index].strip() if len(lines) > index else None


def words(text: str | None) -> str | None:
    """A bash or a JS list of bare words, in one form."""
    return None if text is None else " ".join(re.findall(r"\w+", text))


def check_tweaks(home: str) -> None:
    """Every key of desktop-tweak, against TweakStore's fallback for it."""
    store = SHELL / "config/TweakStore.qml"
    text = store.read_text() if store.is_file() else ""
    shell = dict(re.findall(r'root\.tweakInt\("([\w-]+)", (-?\d+)\)', text))
    shell |= dict(re.findall(r'root\.tweaks\["([\w-]+)"\] \?\? "([^"]*)"', text))

    # By column and not by splitting: the value can be empty, as it is for a
    # cursor theme nobody chose, and the next column would be taken for it.
    script = {}
    header, *rows = ask(home, "desktop-tweak", "show") or [""]
    value, limits = header.find("VALUE"), header.find("RANGE")
    if value < 0 or limits < value:
        problems.append("`desktop-tweak show` no longer prints KEY VALUE RANGE")
        return
    for row in rows:
        script[row[:value].strip()] = row[value:limits].strip()

    for key in sorted(script.keys() | shell.keys()):
        if key not in shell:
            problems.append(f"desktop-tweak has `{key}` and TweakStore.qml has "
                            f"no default for it")
        elif key not in script:
            problems.append(f"TweakStore.qml reads `{key}` and desktop-tweak "
                            f"does not print one")
        else:
            same(f"tweak {key}", script[key], shell[key])


def main() -> int:
    look = SHELL / "config/LookStore.qml"
    wallpaper = SHELL / "config/WallpaperStore.qml"
    switch = BIN / "wallpaper-switch"

    with tempfile.TemporaryDirectory() as home:
        same("opacity", first(ask(home, "desktop-opacity")),
             find(look, r"real opacityDefault: ([\d.]+)"))

        font = ask(home, "desktop-font")
        same("font size", first(font), find(look, r"int fontSizeDefault: (\d+)"))
        same("font family", first(font, 1),
             find(look, r'string fontFamilyDefault: "([^"]+)"'))

        same("colour scheme", first(ask(home, "desktop-scheme")),
             find(SHELL / "config/SchemeStore.qml",
                  r'string schemeDefault: "([^"]+)"'))

        minutes = first(ask(home, "wallpaper-interval", "show"))
        same("rotation interval", minutes,
             find(wallpaper, r"int wallpaperIntervalDefault: (\d+)"))
        same("rotation interval in the timer unit", minutes,
             find(TIMER, r"^OnUnitActiveSec=(\d+)min$"))

        same("wallpaper folder", first(ask(home, "wallpaper-switch", "dir")),
             (find(wallpaper, r"string wallpaperDirDefault: `([^`]+)`") or "")
             .replace('${Quickshell.env("HOME")}', home) or None)

        night = " ".join(ask(home, "night-light", "show"))
        kelvin = re.search(r"temperature: (\d+)K", night)
        same("night light temperature", kelvin and kelvin[1],
             find(SHELL / "NightLight.qml", r"property int temperature: (\d+)"))

        check_tweaks(home)

    # Constants and not settings, so there is nothing to run: both are read.
    for what, bash, qml in (("still extensions", "STILL_EXT", "Still"),
                            ("video extensions", "VIDEO_EXT", "Video")):
        same(what, words(find(switch, rf"^{bash}=\(([^)]*)\)")),
             words(find(wallpaper, rf"wallpaper{qml}Extensions: \[([^\]]*)\]")))
    same("preview frame rate",
         find(switch, r'^PREVIEW_FPS="\$\{WALLPAPER_PREVIEW_FPS:-(\d+)\}"'),
         find(wallpaper, r"int wallpaperPreviewFps: (\d+)"))

    for problem in problems:
        print(f"state-defaults: FAIL {problem}", file=sys.stderr)
    if problems:
        return 1
    print(f"state-defaults: {compared} value(s) written on both sides agree")
    return 0


if __name__ == "__main__":
    sys.exit(main())
