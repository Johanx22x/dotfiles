#!/usr/bin/env python3
"""Every shortcut a theme puts on the keyboard is answered by that theme.

A theme lists its actions in its manifest and `desktop-binds` turns them into
binds for both compositors. That leaves three ways to end up with a key that does
nothing, and no other check here sees any of them:

  - the manifest names an action the theme does not draw;
  - the theme draws a panel its manifest does not name, so nothing can open it
    from the keyboard;
  - the generated file does not load, or takes a chord the tracked config uses.

The generator is run for real, in an empty home, and its output goes through the
same readers tests/bind-parity.py uses on the tracked configs.
"""

import importlib.util
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
SHELL = REPO / "quickshell/.config/quickshell"
SCRIPT = REPO / "bin/.local/bin/desktop-binds"
PROBE = REPO / "tests/fixtures/theme-probe"

spec = importlib.util.spec_from_file_location("bind_parity", REPO / "tests/bind-parity.py")
parity = importlib.util.module_from_spec(spec)
spec.loader.exec_module(parity)

problems = []


def fail(where, message):
    problems.append(f"{where}: {message}")


def uncommented(path):
    return re.sub(r"^\s*//.*$", "", path.read_text(), flags=re.M)


# --- What the core answers by itself, read off the core -----------------------
core = uncommented(SHELL / "modules/Actions.qml")
built_in = set(re.findall(r'case "([a-z-]+)":', core))
files = dict(re.findall(r'file: "([^"]+)"\s*\n\s*action: "([^"]+)"', uncommented(SHELL / "shell.qml")))
surface = {action: file for file, action in files.items()}
# The clipboard is a page of the launcher and has no file of its own.
surface["clipboard"] = surface.get("launcher", "launcher/Launcher.qml")
suggested = json.loads((SHELL / "actions.json").read_text())

if len(built_in) < 4 or built_in != set(surface):
    fail("modules/Actions.qml", f"answers {sorted(built_in)} and shell.qml loads a surface for "
                                f"{sorted(surface)}. The two have to be the same set.")

themes = sorted(p.parent for p in (SHELL / "themes").glob("*/manifest.json")) + [PROBE]
if len(themes) < 3:
    fail("themes", f"found only {len(themes)}")

tracked = {parity.HYPRLAND: parity.read_hyprland()[0], parity.NIRI: parity.read_niri()[0]}
checked = 0

for theme in themes:
    where = theme.relative_to(REPO).as_posix()
    actions = json.loads((theme / "manifest.json").read_text()).get("actions")
    if actions is None:
        fail(where, 'its manifest has no "actions". A theme that offers none says so with {}')
        continue

    qml = "\n".join(uncommented(path) for path in theme.rglob("*.qml"))
    panels = set(re.findall(r'\bpanel: "([^"]+)"', qml))
    handled = set(re.findall(r'onTriggered\(action: string\)[^}]*?"([a-z-]+)"', qml, re.S))

    for action in actions:
        if action in built_in:
            if not (theme / surface[action]).is_file():
                fail(where, f"offers {action} and has no {surface[action]}")
        elif action not in panels | handled:
            fail(where, f'offers {action} and nothing in it answers: no PanelBinding with '
                        f'panel: "{action}", and no onTriggered for it')
    for panel in panels - set(actions):
        fail(where, f"draws the panel {panel}, which its manifest does not list, so no "
                    "shortcut can open it")

    with tempfile.TemporaryDirectory() as home:
        config = Path(home, ".config")
        (config / "quickshell/themes").mkdir(parents=True)
        shutil.copy(SHELL / "actions.json", config / "quickshell")
        shutil.copytree(theme, config / "quickshell/themes" / theme.name)
        shutil.copytree(REPO / "hypr/.config/hypr", config / "hypr")
        shutil.copytree(REPO / "niri/.config/niri", config / "niri")
        env = {"HOME": home, "PATH": os.environ["PATH"]}
        ran = subprocess.run([SCRIPT, "apply", theme.name], env=env, capture_output=True, text=True)
        if ran.returncode or ran.stderr or ran.stdout:
            fail(where, f"desktop-binds: {ran.stdout}{ran.stderr}".rstrip())
            continue
        lua, kdl = config / "hypr/theme-binds.lua", config / "niri/theme-binds.kdl"

        listed = subprocess.run(["lua", REPO / "tests/hl-stub.lua", lua], env=env,
                                capture_output=True, text=True)
        if listed.returncode:
            fail(where, f"theme-binds.lua does not run: {listed.stderr.strip()}")
        made = {parity.HYPRLAND: [parity.normalise(line.split("\t")[0])
                                  for line in listed.stdout.splitlines()]}
        made[parity.NIRI] = [parity.normalise(match["chord"]) for match in
                             (parity.NIRI_BIND.match(line) for line in kdl.read_text().splitlines())
                             if match and "+" in match["chord"]]

        # A key that could not be given is printed, and was already a failure.
        want = sum(len([value["key"]] if isinstance(value.get("key"), str) else
                       value.get("key", suggested.get(name, {}).get("keys", [])))
                   for name, value in actions.items())
        for side, chords in made.items():
            checked += len(chords)
            if len(chords) != want or len(set(chords)) != want:
                fail(where, f"asks for {want} keys and {side} gets {chords}")
            for chord in set(chords) & set(tracked[side]):
                fail(where, f"{chord} is already bound in the tracked {side} config")

        if shutil.which("niri"):
            valid = subprocess.run(["niri", "validate", "-c", config / "niri/config.kdl"],
                                   env=env, capture_output=True, text=True)
            if valid.returncode:
                fail(where, f"niri refuses the result:\n{valid.stderr}")

if not checked:
    fail("desktop-binds", "generated no shortcut for any theme")

for problem in problems:
    print(f"theme-actions: FAIL {problem}", file=sys.stderr)
if problems:
    sys.exit(1)
print(f"theme-actions: {len(themes)} themes, {checked} shortcuts, every one of them answered")
