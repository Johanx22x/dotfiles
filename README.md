<div align="center">

# dotfiles

**Arch Linux · Hyprland or niri · Quickshell**

The accent is generated from the wallpaper. Every other colour comes from a
scheme, and the whole desktop wears it.

<br>

<img src="assets/preview-1.png" width="70%" alt="Desktop on a purple wallpaper: the settings panel on its Appearance tab, the island open with the music player and calendar, the dotfiles repo in the browser, Celluloid, Neovim and zathura">

<sub>Every accent above comes from the image behind it.</sub>

<br>
<br>

| | |
|---|---|
| **Compositor** | Hyprland in Lua, or niri in KDL — same keybinds either way |
| **Shell** | Quickshell — bar, island, launcher, notifications, settings |
| **Terminal** | kitty · zsh · starship |
| **Editor** | Neovim |
| **Browser** | Zen |
| **Files** | Nautilus · ranger |
| **Media** | Celluloid · Loupe · zathura |
| **Colour** | matugen, over a swappable scheme — Tokyo Night, Catppuccin Mocha or Gruvbox |
| **Session** | SDDM · GRUB · btrfs snapshots with snapper |

</div>

---

## Requirements

Arch Linux or an Arch-based distribution, `git`, a user with `sudo`, and a
network connection. Everything else the installer offers to fetch. Enable
`[multilib]` in `/etc/pacman.conf` first if you want the Steam packages — the
installer says so by name when it finds one it cannot reach without it.

## Install

```sh
git clone https://github.com/Johanx22x/dotfiles.git ~/dotfiles
cd ~/dotfiles && ./install.sh
```

It opens with a table: every unit, what state this machine is in, and a tick
box. The boxes arrive ticked for everything that is missing or has drifted, so
on a clean machine the first Enter means "yes, set this up" and every Enter
afterwards means "catch up on what has changed". What you tick is remembered, so
the second run is shorter than the first.

The compositor is the one thing settled before the table, because it decides
what gets installed and what gets linked. The menu asks it every run, with the
answer already known preselected — what the profile says, or failing that
whichever of Hyprland and niri is installed — so a bare Enter keeps it, and
picking a different one is how a second compositor gets added later. `check`,
`update` and `apply` never ask: they take the same answer without offering it.
`--compositor=hyprland|niri|both` overrides either way, and the menu and
`update` both write it to the profile when it is given. See
[Compositors](#compositors) below.

| | |
|---|---|
| `packages` | `packages/required/*.txt` and the chosen compositor's list — repo or AUR, worked out per name |
| `optional` | `packages/optional/*.txt`: apps, backup, fonts, gaming, hardware, input-method, neovim. Tick a pack, or open one and tick packages inside it. `laptop` is a group as well and is not a box: it follows the laptop answer |
| `gpu` | `packages/gpu/<vendor>.txt`, with the card read off the bus and `none` as a real answer |
| `symlinks` | `stow` links the config into `$HOME` |
| `seeds` | copies `seeds/` where nothing exists yet — never overwrites |
| `nvim` | clones [Johanx22x/nvim](https://github.com/Johanx22x/nvim) into `~/.config/nvim` |
| `cursors` | downloads the Material Bibata pack into `~/.icons`, checksummed before it is unpacked |
| `palette` | a first `wallpaper-switch random` so the generated colour files exist |
| `shell` | `chsh -s /usr/bin/zsh` |
| `services-user` | the wallpaper and battery timers, and the polkit agent |
| `services-system` | SDDM, NetworkManager, bluetooth, the daemon that puts snapshots in the GRUB menu, and the snapshot, TRIM, mirror and cache timers |
| `laptop` | battery and brightness widgets, and the `laptop` package group behind them — asked, because no detection can answer it, and asked before the groups are settled so `brightnessctl` goes in with them |
| `monitors` | says whether every attached screen is recorded, and prints the command that records one |

It refuses to run as root or off Arch. A package it cannot install is reported
and does not take the rest of the run with it. If files are in the way of the
symlinks it lists them and offers to move them to
`~/dotfiles-replaced-<timestamp>` — all of them or none, never deleting and
never adopting.

The one thing it does delete is a link this repo made to a file this repo no
longer has: an update that removes a file leaves the symlink behind pointing at
nothing, for ever, and a dangling `.qml` under `~/.config/quickshell` is read by
the shell on its next start. `check` counts them and `apply symlinks` removes
them — only symlinks, only ones that resolve into this repo and resolve to
nothing, and only under the paths the packages say `stow` writes to. A broken
link that belongs to something else, like Discord's `SingletonLock` or
Firefox's `lock`, is none of its business and stays where it is.

**Left to you:** the monitor layout, if the table listed a screen as not
recorded. That is a decision about where the screens physically are, and
nothing here can guess it.

**And everything outside `$HOME`.** The installer does not touch `/etc`: no unit
writes there and none reports on what is there. Two of them read it to answer a
question about this machine — whether zsh is in `/etc/shells`, whether
`[multilib]` is on — and that is the whole of the traffic. What this machine
needs out there is kept in `system/` as documentation and applied by hand — see
[`system/README.md`](system/README.md), which says what each file is for and
which of them are about **this** machine rather than about a setup.

## Checking

```sh
./install.sh check
```

The same table, read-only. It uses no `sudo`, writes nothing, and is safe to run
at any moment on a working machine — which is the point of it: the way a desktop
like this goes wrong is quietly. A file that stopped being linked because `stow`
was never re-run, a timer that has been reporting `not-found` for a month, a
package that left with a dependency. None of that has a symptom until the day it
does.

It exits 1 when a unit that applies to this machine is not `ok`, so it works
from a keybind or a script, and `--json` gives the same answer to something that
would rather read it than look at it.

```sh
./install.sh check --json | jq -r '.[] | select(.kind != "ok") | .id'
./install.sh apply symlinks        # repair one row of the table
```

`apply` does exactly the units you name and does **not** pull in what they
require — the point of it is fixing one thing. It says what is missing
underneath, and `--with-requires` chains them if that is what you meant.

Every mode says in its **exit status** whether it did what it was asked: zero
when everything worked, non-zero when anything at all did not, whether it ended
the run or only got a line in the summary. So `./install.sh update && hyprctl
reload` means what it looks like.

## Updating

```sh
cd ~/dotfiles && git pull
```

The config lives in `$HOME` as symlinks back into this repo, so a pull is
already live for every file that was linked before. What a pull cannot do on its
own is add a package, link a file that is new, remove the link of one that is
gone, or enable a unit that did not exist yesterday:

```sh
git pull && ./install.sh update
```

`update` is for a machine this repository has already been set up on, and there
it asks nothing: it reads what the profile says this machine wanted, applies
whatever of that is not already in place, and runs the reload hooks. **It does
not pull by itself** — this repo is worked on from several sessions at once, and
a `git pull` hidden inside a command that also installs things is a surprise at
the wrong moment. `--pull` is there for an unattended run and is `--ff-only`.

**A checkout that has never run the installer is the other case, and the command
for it is the bare `./install.sh`.** There is no profile on such a machine, and
both halves of what `update` promises come apart without one. It is not silent:
nothing has recorded which compositor or which GPU, so it stops and asks, in a
mode built for nobody being there. And it is not selective: a unit the profile
has never heard of defaults to *yes*, so it applies the whole set instead of a
chosen one. `./install.sh` builds the profile first — the menu, the boxes, one
confirmation — and `update` is the right command from the second time onward.

Only niri picks the changes up reliably on its own — it holds no inotify watch
and polls its config every 500 ms, so nothing a pull or a relink does to the
file gets past it. Hyprland manages too in every case that was tried, but its
watch dies for good, and silently, if the file is ever unlinked with a gap
before it comes back, so it is worth telling. The shell has to be told too:

```sh
hyprctl reload && hyprctl configerrors    # Hyprland, and only if hypr/ moved
qs kill && qs -d --no-duplicate           # Quickshell
```

The shell has to be **restarted and not reloaded**, and there is no gentler
option — this was measured, after a cleverer-looking one had already shipped
and turned out to be a no-op. Quickshell reloads when the *content* of a `.qml`
file it is watching changes, which is what makes editing one feel live. A
`git pull` does not change content, it replaces inodes, and the watches die
with them: live file watches go from 122 to **zero**, nothing is logged, and
after that no filesystem operation reaches the shell at all — not touching a
file, not `chmod`, not creating or deleting one in the watched directories, not
even `stow -R`. Starting the process again is the only thing that works, and
one successful load re-registers every watch.

Know the asymmetry before automating it: a *reload* that cannot parse the tree
leaves the shell up on the code it already had, while a *start* on that same
tree exits 255 and leaves no bar, no island and no launcher until it is fixed.

`hyprctl reload` always answers `ok` and exits 0 — and so does `hyprctl
configerrors`, on a syntax error, on an unknown key and on a clean config
alike. Neither status means anything; the errors are the output.

`~/.config/nvim` is a separate repository and updates on its own.

### Without a terminal

Everything above is the second time onward, which is exactly the part that was
tedious: none of it announces itself, so keeping a machine current meant
remembering to go and ask. The shell asks instead.

There is a widget on the bar — **Updates**, next to the gear — carrying the
number of units that are not `ok`, in the same colours the check table uses:
yellow for `missing`, red for `drift`. Clicking it opens the **Updates** page in
the settings window, which is the check table with a chip per row, the optional
packs as boxes you can open package by package, and a button.

It runs `./install.sh check --json` — the same read-only mode, taking the same
three seconds — and it does **not** run it on a timer. It checks once a quarter
of a minute into a session, when the machine comes back from suspend, when the
page is looked at, after it has applied anything, and whenever it is asked:

```sh
qs ipc call updates check     # look again now
qs ipc call updates status    # what it last found, as a sentence
qs ipc call updates open      # open the page
```

**It never runs anything as root.** The units that write into `$HOME` —
`symlinks`, `seeds`, `nvim`, `cursors`, `palette`, `services-user`, `laptop`,
`monitors` — run from the button, in your session, as you. The ones that install
packages or change your login shell open a terminal running the same command you
would have typed:

```sh
kitty --hold --directory ~/dotfiles -e ./install.sh apply packages
```

`pkexec` and the polkit agent are deliberately not used. They would run the
whole installer as root, and a `~/.config` owned by root is how a desktop stops
being editable by the person who owns it — which is why `install.sh` refuses to
run as root at all. Splitting privilege inside one process is worse than not
splitting it.

Ticking a pack writes the same `${XDG_STATE_HOME:-~/.local/state}/dotfiles-profile`
that `update` reads, so the window and the terminal are two ways of saying one
thing rather than two places to say it.

**The page also takes the update itself.** It runs `git fetch` — remote-tracking
refs only, nothing that touches the working tree — so the first row can say how
many commits behind origin this checkout is, and **Pull and update** opens a
terminal running `./install.sh update --pull`, then reloads the compositor if
the pull moved `hypr/`, then restarts the shell. That last step is not optional
and is why it is a terminal rather than a button in the window: a shell cannot
restart itself and then report on how it went. If what was pulled does not load,
the terminal stays open with the file and the line in it. The whole account is
in `quickshell/.config/quickshell/modules/installer/InstallerState.qml`.

One thing it will not do: **a first install is still a terminal** — a fresh
clone has no desktop to draw on.

## Compositors

Two flavors, chosen at install time and switched at the display manager. They
are not exclusive: answer **both** and each session appears separately in SDDM,
so one can be tried without dismantling the other.

**Adding the second one later** is the same question asked again. Run
`./install.sh` and pick **both** where the menu offers the compositor, or choose
it under *Compositor* on the Updates page of the settings window — either way
the profile is updated and the check table fills with what the new compositor
needs, which the ordinary apply path then installs and links. Unattended, it is
`./install.sh update --compositor=both`, which remembers the answer. Taking a
compositor away is the same choice in reverse and **removes nothing**: no unit
uninstalls a package, and the links its stow package made stay where they are.

Built and tested against **Hyprland 0.56** and **niri 26.04**. Where a version
matters — and it does more than once, because both move fast — the config says
so next to the line that depends on it.

| | Hyprland | niri |
|---|---|---|
| Model | dynamic tiling (dwindle) | scrollable tiling (columns) |
| Config | `hypr/` — Lua, inotify + `hyprctl reload` | `niri/` — KDL, polls every 500 ms |
| Packages | `packages/compositor/hyprland.txt` | `packages/compositor/niri.txt` |
| Session | `uwsm` | `niri-session` |
| Portal | `xdg-desktop-portal-hyprland` | `xdg-desktop-portal-gnome` |
| Workspaces | numbered, permanent | dynamic, renumbered as they empty |
| Blur | global, behind anything translucent | per window, asked for by a rule |
| Blue light | `hyprsunset` | `wl-gammarelay-rs` |

**Every keybind is the same in both.** Four Hyprland actions have no niri
equivalent, and rather than leave those chords dead each went to the nearest
thing niri actually does: pseudotile cycles the preset column widths,
togglesplit stacks the column as tabs, pin jumps between the floating and tiled
layers, and the magic scratchpad — niri has none, and faking one cost a
permanent workspace — became "back to the previous workspace".

What niri can do and Hyprland cannot is bound on chords that were free: the
overview on `SUPER + Tab`, moving and consuming columns, the ends of the strip,
monitor focus. Every one of those decisions is written next to the bind it
belongs to in `niri/.config/niri/config.kdl`.

**Workspaces behave differently and that is not configurable.** niri creates
them as you need them and renumbers when one empties, so `SUPER + 3` is the
third workspace *at that moment*. Ten named, permanent ones were built to fix
that and then taken out again: named workspaces exist whether or not anything is
on them, so the overview always showed ten slots with nine empty. The bar can
filter empties; the compositor's overview cannot. Stable numbers or an honest
overview — there is no third option, and the trade-off is written into the
config.

### Adding a third one

The shell never asks which compositor is running. It asks what the running one
**can do**, and draws accordingly — so a compositor that cannot report window
counts, or has no way to grab focus, is a supported case rather than a broken
one.

```
quickshell/.config/quickshell/
  Compositor.qml                the facade — the only file that knows there is
                                more than one
  compositor/
    CompositorBackend.qml       the contract: every property has an empty
                                default, every capability defaults to false
    HyprlandBackend.qml
    NiriBackend.qml
bin/.local/bin/compositor       the same idea for shell scripts:
                                `compositor is niri`, `compositor can gamma`
```

A new backend is one file, one `Component` and one `case` in the detector.
Nothing else changes, because every consumer already handles the "cannot"
path — niri exercises it today. **An unknown compositor is supported too:** with
no match the plain contract loads, so the bar, clock, tray and notifications
come up while the compositor-dependent parts stay away, and the settings pages
that need one are not offered at all.

Anything answerable through a protocol everyone speaks lives in the base rather
than in a backend — fullscreen detection goes through
`wlr-foreign-toplevel`, and logout falls back to logind — so a new compositor
gets those for free.

**Settings reach both flavors through one script.** `desktop-tweak` — the old
`hypr-tweak`, renamed once it stopped being about one compositor — keeps a
single state file and writes an override layer per flavor: `tweaks.lua` for
Hyprland, `tweaks.kdl` for niri, both gitignored and both read last by their
config. Applying differs and nothing else does: Hyprland is told with `hyprctl
eval`, while niri watches the files it includes, so writing one is what applies
it.

`desktop-monitors` — the old `hypr-monitor` — does the same for the display page:
it lists what is connected in one shape whichever compositor answered, applies a
provisional change, and writes the confirmed one into `monitors.lua` or
`monitors.kdl`. The one thing that is **not** symmetric is what that file is.
Under Hyprland it is an override layer on top of `outputs.lua`, the untracked
hand-written file `hyprland.lua` reads before anything names a monitor; under
niri it is the only declaration of any output there is,
because an `output` block in an included file is ignored when the including file
names the same monitor. So `config.kdl` declares none and includes the generated
file first — and the display page's *Copy config* chip, which hands you a block
to paste into the tracked config, is not offered there: pasting one in would
shadow the generated file for good.

The niri flavor gets a **second** generated file out of the same script and the
same choice, `main-monitor.kdl`, and it is second because the two want opposite
positions. It carries the main-monitor choice as `open-on-output` on the five
window rules that have to open there — games, Big Picture, the capture card,
RetroArch and Resolve — and a window rule has to be included *after* the rules it
overrides, where an output block has to come *first*. With no such file those
five rules carry no `open-on-output` and their windows open wherever niri
decides. Hyprland needs no equivalent: `monitors.lua` reassigns `MONITOR_MAIN`
and `gaming.lua` reads it afterwards. Which is also what happens there with no
file at all — the field falls out of the rule and the window opens on the
focused monitor — so the two flavors degrade the same way.

### What niri cannot do

Not a to-do list — these were each tried, measured and written down:

| | |
|---|---|
| **Per-device input** | niri has none at all, so the DualSense touchpad quirk has no home. The equivalent is a libinput rule in `/etc`, which `install.sh` does not touch |
| **Window geometry** | `tile_pos_in_workspace_view` is null even for visible windows, so *record a window* cannot snap to one and falls back to a free drag |
| **Make main** | only moves the shell. Which monitor games open on is an `open-on-output` on their window rules, and a generated copy of that would go out of step |
| **Shared workspaces** | a workspace belongs to one monitor. Focusing one that lives on the other moves focus there, which is as close as it gets |

And for gaming, unchanged by any of this: niri has no explicit sync, no
tearing control, Steam Input does not move the cursor, and Alt+Tab shrinks
fullscreen Steam games. Those are upstream.

One mapping is close rather than exact: Hyprland has two gap values and niri
has one, so the inner gap maps directly and the outer becomes a strut.

## Layout

**Most** top-level directories are stow packages, mirroring their path under
`$HOME`, so `stow hypr` links `~/.config/hypr/hyprland.lua` back into the repo:

```
zsh   hypr    niri        quickshell  kitty   matugen  shell
gtk   media   openrgb     systemd     bin     ranger   icons   zen
brave gaming  fontconfig  backup
```

Eight are not, and the difference matters:

| | |
|---|---|
| `seeds/` | **copied**, once, and never again — `seeds/README.md` opens by forbidding `stow seeds` in bold. These are the files applications rewrite, so a symlink into the repo would mean a dirty tree on every machine |
| `system/` | the `/etc` layer, which pacman owns and would leave `.pacnew` files beside. Copies and recipes, **documentation and applied by hand** — the installer has no unit for them, and half of them describe this one machine. See `system/README.md` |
| `packages/` | the package lists, grouped by what they are for |
| `schemes/` | the colour schemes and the vocabulary that names their roles. Read out of the checkout by `desktop-scheme`, not linked anywhere — they are repository content, not machine state |
| `lib/` | the installer's own code: the unit registry and one file per unit |
| `docs/adr/` | the decisions that have no single file to live beside — why the desktop is split into a host, a theme and a scheme, why the accent is not a setting, and why one word gets one definition. Everything else is argued in a header next to the code it constrains |
| `tests/` | the checks CI runs — every one of them, on every pull request |
| `assets/` | the screenshots at the top of this file |

**A new file in a package needs `stow` again**, which is invisible almost all
the time — what usually changes is a file that is already linked, and editing
that file *is* editing the repository. It stops being invisible where a program
finds its features by listing a directory, and
`quickshell/.config/quickshell/themes/` is the one that bites: the shell reads
`~/.config/quickshell/themes`, which `stow --no-folding` fills with one symlink
per file, so a theme copied into the checkout is **not** offered by the settings
window and nothing on screen says why until `./install.sh apply symlinks` has
linked it. `check` is what sees it — it reports the files a package has that
`$HOME` does not, and the directory they are in. `schemes/` in the table above
is the opposite case, and that is what "read out of the checkout" earns it: a
new colour scheme is picked up with no `stow` at all.

`bin/` holds the scripts that own everything the shell can change at runtime —
the wallpaper, the palette, the opacity, the monitors, the input method — so any
of it can be driven from a terminal and the settings window follows.
`bin/.local/bin/compositor` is how those scripts find out what they are running
under.

## Wallpapers, colour and themes

What this desktop looks like is three separate decisions, and keeping them apart
is what lets any one of them change without the other two:

| | |
|---|---|
| the **wallpaper** | picks the accent — the one colour the image gets a say in |
| the **scheme** | is every other colour: surfaces, text, outlines, the sixteen ANSI slots, the alert colours — on the whole machine, not just the shell |
| the **theme** | is the drawing: shape, layout and motion, and no colour at all |

Where those lines are drawn, what each layer owns and what the split cost is in
[`docs/adr/0001-split-the-desktop-into-a-host-a-theme-and-a-scheme.md`](docs/adr/0001-split-the-desktop-into-a-host-a-theme-and-a-scheme.md).

### The wallpaper

**This repository ships no wallpapers.** The whole palette is generated from the
one that is set, so the collection is the one thing a clone cannot bring with
it: pick your own. The default collection is `~/Pictures/wallpapers` — the
installer creates it and then fails that step, by name, if nothing is in it —
and the settings window can point it somewhere else.

`wallpaper-switch` sets the wallpaper and then runs `desktop-colours`, which has
matugen render fourteen untracked files: two for kitty, one each for GTK 3 and GTK 4, Hyprland,
**niri**, Qt, zathura, ranger, fastfetch, cship and the shell, and two for Zen.
**One render carries both halves.** The scheme file is merged into it with
`--import-json`, so a wallpaper change and a scheme change are the same
operation and no application is ever left holding half a palette. It is
all-or-nothing too: matugen writes *none* of the fourteen if one role fails to
resolve, so a broken scheme is a failed render and a notification rather than a
desktop with one application quietly out of step.

**The LEDs in the case can follow the accent too**, through OpenRGB. It is off
until `desktop-lights on`, and dim on purpose: `desktop-lights brightness` takes
the strongest channel, 1 to 255, and starts at 20. `desktop-lights off` leaves
the LEDs as they are. It needs the `openrgb` package, which is in the optional
hardware group, and keeps one OpenRGB server running so that the hardware is
searched once per session and not on every colour.

**Zen needs one thing done by hand.** Its theming reads out of a profile with a
fixed name, `~/.zen/rice`: a stable path is the only thing stow and matugen can
write into, and the profiles Zen makes for itself are random `xxxxxxxx.Default`
names. Nothing here creates it — no unit touches `~/.zen/profiles.ini` — so
until that profile is declared there and made the default, the linked
`~/.zen/rice/` is an orphan and the browser theming silently does nothing. What
has to be true, and why, is at the top of `zen/.zen/rice/user.js`.

A wallpaper can also be a video: `mp4` `webm` `mkv` play with hardware decoding,
and keep playing when covered, while stills and animated GIFs go through awww.

Videos are played by `skwd-wall-vk`, from
[skwd-paper](https://github.com/liixini/skwd-paper), which fades from one to the
next and takes a fifth of the processor time mpvpaper did. It is a beta, so
mpvpaper stays installed: it plays any video the other one does not draw, and
all of them where `skwd-paper-bin` is missing. `wallpaper-switch engine
mpvpaper` puts it back in charge.

You pick one by looking at it. **SUPER + SHIFT + W** opens a fullscreen carousel
of the collection — one wallpaper open in the middle, two tall slices of the next
ones on each side, and every live one playing. Enter applies, Escape leaves the desktop as it was. The
settings window keeps what is around the collection: which folder it is, how
often it rotates by itself, and which wallpaper is on the desktop now.

**Each monitor can have its own.** With more than one connected, the carousel
has a monitor picker beside its tabs (Ctrl + S cycles it): *Both* puts the
wallpaper everywhere, a monitor's name puts it on that one alone. The rotation
gives every monitor a different one. The colours come from the main monitor's
wallpaper and nothing else, so changing another one recolours nothing.

```sh
wallpaper-switch next | prev | random | reapply
wallpaper-switch set ~/Pictures/wallpapers/loop.mp4
wallpaper-switch set ~/Pictures/wallpapers/a.png --output HDMI-A-1   # one monitor
wallpaper-switch primary                 # the monitor the colours come from
wallpaper-switch dir                     # print the collection folder
wallpaper-switch dir ~/Pictures/walls    # move it
wallpaper-switch dir pick                # move it, with a folder chooser
wallpaper-switch still                   # freeze a live wallpaper where it is
wallpaper-switch thumbs                  # rebuild the caches the carousel draws
```

Those caches are three, under `~/.cache`, one entry each per wallpaper: a 960 px
thumbnail of every one of them, because decoding a 4K PNG to fill a card costs a
fifth of a second; and, for the videos, a still frame — because nothing else can
draw one — and a directory of numbered JPEGs, six seconds at 15 fps and 960 px
wide, which is what the carousel flips through. **The carousel no
longer decodes video at all.** A short clip and a media player were the previous
design and the player was the cost: on this hardware it holds a CUDA context and
412 MB of VRAM for as long as it exists and takes a quarter of a second to
build, which is what made stepping through it stick. The measurements are
in `bin/.local/bin/wallpaper-switch`, beside the numbers they justify. All four
are built in the background, skipped when they are already newer than their
source, and swept when a wallpaper goes away.

**Video wallpapers from Wallpaper Engine's Workshop** come in through
`wallpaper-workshop`. It searches without a key or a login and downloads with
`steamcmd`, which needs an account that owns Wallpaper Engine. Only the video
items are offered, because they are ordinary files the carousel already plays;
scenes and web wallpapers need Wallpaper Engine's own renderer. What it downloads
lives in `~/.local/share/wallpaper-workshop`, and the collection gets a link in
its `workshop/` folder.

```sh
wallpaper-workshop search cyberpunk rain     # trending videos that match
wallpaper-workshop search --sort top --tag "3840 x 2160"
wallpaper-workshop login STEAM_ACCOUNT_NAME  # once; steamcmd asks the password
wallpaper-workshop get 3186100917 --set      # download it and put it on
wallpaper-workshop list | remove ID
```

In the carousel it is the **Workshop** tab: **Tab** switches to it, typing
searches, **Ctrl + F** opens the filters (sort, trend window, resolution, genre,
Mature), **Enter** downloads the one in the middle and puts it on, and **Shift +
Enter** only downloads it. The slice fills as it downloads, **Esc** cancels, and
when it is done the carousel is back on your collection with the new one in the
middle. **Del** on a Workshop wallpaper in the collection removes it again. The
Mac theme draws this tab; the others show what was downloaded in their
collection.

steamcmd runs with a home of its own under `~/.local/share/wallpaper-workshop`:
next to the Steam client it would otherwise share the client's `config.vdf`,
and the client open beside it drops steamcmd's saved login.

The search reads the results the Workshop page embeds in itself, which Valve
can change. A Steam Web API key in `~/.local/state/wallpaper-workshop/api-key`
switches it to the official API instead.

### The accent, and why it is not a setting

The wallpaper chooses **which** accent the desktop wears. The scheme decides
**what** that accent is, and those are two different questions.

matugen is asked what colour the image is and nothing else — a dry run that
writes no file — and that colour is then **snapped onto the nearest of the
twelve chromatics the scheme publishes**. So a blue picture gives `#7aa2f7`
under Tokyo Night, `#458588` under Gruvbox and `#89b4fa` under Catppuccin, and
the accent can never be a colour the scheme would not print. Checked over the
whole collection, 66 wallpapers against 3 schemes: 198 accents, none of them
from outside the scheme file it came from.

**And it keeps the scheme's tonality and not only its hue**, which is the half
snapping alone did not fix. Hand matugen a seed and it re-derives the Material 3
family from it, keeping the hue and replacing the lightness and the chroma with
Material 3's own — which puts every scheme's primary at L\* 80 whatever the seed
was, so Gruvbox's muted `#83a598` reached the screen as a mint and a restrained
palette came out as loud as a loud one. So the nine accent roles the templates
actually read are built here, out of the scheme's own colours, and matugen is
given them rather than asked for them. Nothing invents a colour: the
accent is the snapped colour unaltered, the other roles are the scheme's own
chromatics a turn round the wheel from it, or its own surfaces and text, or a
mix of two of them.

**There is no accent picker, and there used to be.** A control offering
*Wallpaper / Scheme / a hex you type* was built, shipped and removed: the accent
is the picture's contribution to the desktop, and an accent the picture had no
part in is a second scheme sitting on top of the first. The whole of that
reversal — including the two real faults the extra sources were papering over,
and what confining the accent costs a low-contrast palette like Gruvbox — is in
[`docs/adr/0002-take-the-accent-from-the-wallpaper-through-the-scheme.md`](docs/adr/0002-take-the-accent-from-the-wallpaper-through-the-scheme.md).
The algorithm, the candidate set and the measurement behind the distance metric
are in `bin/.local/lib/scheme-accent.py`.

### The colour scheme

**A scheme is a file.** `schemes/` holds three: `tokyo-night.json`,
`catppuccin-mocha.json` and `gruvbox-dark.json` — Tokyo Night, Catppuccin Mocha
and Gruvbox Dark Medium. Tokyo Night is what ships and what a fresh clone gets.
`desktop-scheme` is the dial:

```sh
desktop-scheme                    # the scheme in effect
desktop-scheme list               # name<TAB>label, one per line
desktop-scheme gruvbox-dark       # set it — `set gruvbox-dark` spelled out
desktop-scheme show               # every field this script keeps
desktop-scheme path               # where the scheme file is
```

Nothing in that script renders a colour. Setting a scheme ends in
`desktop-colours`, the same render a wallpaper change ends in, so the fourteen
files are written again without redrawing the wallpaper, and every
consumer picks the change up exactly as it does on a wallpaper change — kitty by
signal, niri by watching its include, GTK and Zen at the next start.

**Adding one is dropping a file in `schemes/`, and there is no `stow` step.**
`schemes/` is not a stow package: it holds no dotfile, nothing is linked into
`~/.config`, and the files are read out of the checkout — so a scheme saved into
that directory is offered by `desktop-scheme list` and by the settings window
straight away. That is the opposite of how a theme behaves, and it is deliberate:
these are repository content, not machine state.

What a scheme has to contain is **78 colour roles**, and
**`schemes/README.md` is the authority on what each one means** — read it before
writing a scheme or touching a template. The shape is matugen's own and not a
flat map:

```json
{
  "_meta": { "label": "Tokyo Night", "variant": "dark", "source": "…" },
  "colors": { "ui_bg": { "default": { "color": "#1a1b26" } } }
}
```

The filename is the scheme's identity — there is no `name` field that could
disagree with it — and `_meta.label` is the only thing a person sees. Everything
matugen must not read goes under `_meta`, because matugen puts every top-level
key into one flat template context and each new one is another name that could
collide with a role. The `ui_` / `term_` / `sem_` / `fb_` prefixes are
load-bearing for the same reason: an unprefixed `surface` or `outline` in a
scheme file would silently override the Material 3 role of the same name that
the wallpaper derived.

```sh
tests/scheme-roles.py
```

is what keeps the vocabulary and the files from drifting. It parses the role
tables out of `schemes/README.md`, checks every scheme against them, and re-runs
`jq -S` to fail a file that is not already in sorted canonical form — so the
layout is mechanical rather than maintained. Run it after writing one. A role a
scheme leaves unfilled is not a wrong colour on screen; it is no colour at all,
because the render writes nothing.

### The theme

**A theme is a directory**, under `quickshell/.config/quickshell/themes/`, and
what makes it one is a `manifest.json` inside it. `genesis` is the first, and it
is the look this desktop has always had under a name. A theme owns shape, layout
and motion — the bar's height, the pill radius, the shape of a notification
card, in `theme.json` — and it owns no colour at all, which is why it is not
named after one: genesis under Gruvbox and genesis under Tokyo Night are further
apart than two wallpapers ever made it, and both are still genesis.

Copying one is the whole of making one, and the last command is the one that is
easy to miss:

```sh
cd quickshell/.config/quickshell/themes
cp -r genesis tokyo                  # nothing inside it needs renaming
$EDITOR tokyo/manifest.json          # "name" and "title"
cd -
./install.sh apply symlinks          # link the new directory into ~/.config
```

**That last command is not optional and skipping it fails silently**, which is
the one thing here worth reading twice. The shell reads
`~/.config/quickshell/themes`, which `stow --no-folding` fills with one symlink
per file, and it has no way to see this checkout — a directory that exists only
in the repository has nothing at all on the other side. So an unstowed theme is
not a greyed-out row carrying a reason. It is **no row**: the picker still lists
one theme, nothing is logged, and nothing on screen says why. The installer is
the only part of this that can see the checkout and `$HOME` at once, and it is
the only one that says so. Measured in a scratch home with a second theme
dropped into the repository and not stowed, `./install.sh check` reports:

```
missing  symlinks  Symlinks -- 30 not linked under ~/.config/quickshell/themes/probe
```

`apply symlinks` is what fixes it. See [Layout](#layout) for why the links are
per file in the first place.

A theme whose manifest *can* be read but asks for an interface this shell does
not speak is the opposite case and is handled the opposite way: it is listed,
greyed out, with the reason where "use" would be. Hiding it would be the same
silence one step earlier, and the person it happens to is whoever just dropped a
theme in and came to the settings window to find out why nothing changed.

Set `theme` to `tokyo` — in the settings window, or in `config.json` — and the
shell draws the copy. The eight surfaces are torn down and rebuilt out of the
new directory with no config reload, and what a swap looks like on screen is
about an eighth of a second in which the shell is simply absent, waiting on the
new layer surfaces to be configured and painted. Nothing crossfades, and that is
on purpose: the swaps *without* that gap are the ones with a fault in them, where
the old bar and the new bar are on the screen at once.

**A theme may pin a scheme.** `"palette": {"source": "pinned", "scheme":
"gruvbox-dark"}` in its manifest means the whole desktop wears Gruvbox while
that theme is drawn — terminal included, not just the shell — and the scheme you
picked for yourself comes back when you leave it. It is emphatically not a
palette only the shell reads; `Theme.qml`'s palette section is where that
contract is written down, and
[`docs/adr/0003-one-definition-for-a-word-that-crosses-a-language-boundary.md`](docs/adr/0003-one-definition-for-a-word-that-crosses-a-language-boundary.md)
is why it has exactly one definition.

Two documents carry the rest, and they are the ones to read before writing a
theme rather than copying one: `themes/genesis/README.md` is the seam — what the
host owns, what the theme owns, and what deliberately did not move — and
`themes/genesis/components/README.md` is the four pieces that the core and a theme
share, and the rules for them.
`tests/theme-interface.py` is what checks a theme, and it derives the list of
files a theme must provide from the host's own call sites rather than from a list
anybody maintains.

### Where all of it is in the settings window

**Appearance** opens with **Theme** — one row per theme it can see, greyed out
with a reason if the shell cannot draw it — and then **Colour**, one row per
scheme. That second list says "Applying…" on the row that was clicked and takes
no clicks anywhere until the render lands, because applying a scheme is fourteen
files and several applications signalled, and three clicks in a row would be
three renders with the last to *finish* winning rather than the last one asked
for. Below those sit transparency, the window numbers, the pointer and the type,
which all move a number. There is no accent control, deliberately.

**Wallpaper** keeps what is around the collection — which folder, how often it
rotates by itself, and which wallpaper is on the desktop now. It is not a picker:
picking happens in the carousel, on **SUPER + SHIFT + W**.

## Backups

`borg` for the archives and `borgmatic` for the policy around them, on a daily
user timer. What is saved is the irreplaceable and only that — `~/.ssh`,
`~/.gnupg`, `~/Projects`, `~/Documents`, `~/Pictures`, about 2.7 GB — because
everything else on this machine is a package, a lockfile or a download away
from coming back.

`backup/.config/borgmatic/config.yaml` is tracked and holds the whole policy:
the sources, the excludes, how long archives are kept and how often borg is
asked to verify itself. Every choice in it is commented with the measurement
behind it — `~/Projects` is 189,883 files, and 176,342 of those are inside a
`node_modules`, which is why one exclude line takes the nightly walk down to
13,541 files and 2.1 GB.

**The two values that belong to one machine are never committed.** Where the
archives go and what opens them live in `~/.config/borgmatic/local.env`, which
is gitignored, and the tracked config reads them as `${BORG_REPO}` and
`${BORG_PASSPHRASE}`. This repository is public, so `tests/backup-secrets.sh`
runs in CI and fails the pull request if either one is ever written out as a
literal.

```sh
backup            # what the last run did, and when the next one is
backup run        # create, prune and check now — what the timer calls
backup list       # the archives in the repository, newest last
backup restore    # print the recipe for getting a file back, run nothing
```

### Setting it up

Nothing starts by itself. These are the commands, in order, and they are the
only ones — after the last of them the machine backs itself up nightly.

```sh
# 1. The tools. ./install.sh apply optional, with the backup group ticked,
#    does the same thing.
sudo pacman -S --needed borg borgmatic

# 2. Link the configuration and the units. `backup` is not in the installer's
#    stow list yet, so it is linked by hand.
cd ~/dotfiles && stow --no-folding -t ~ backup systemd bin

# 3. This machine's own two values, with a fresh passphrase. Change the path
#    to wherever the archives should go — a second disk, an external drive.
install -d -m 700 ~/.config/borgmatic
install -m 600 /dev/null ~/.config/borgmatic/local.env   # mode first, contents after
printf 'BORG_REPO=%s\nBORG_PASSPHRASE=%s\n' \
    /mnt/datos-nvme/borg "$(openssl rand -base64 32)" \
    > ~/.config/borgmatic/local.env

# 4. READ IT NOW AND PUT THE PASSPHRASE SOMEWHERE THAT IS NOT THIS MACHINE.
#    A password manager, a piece of paper, anywhere else. Step 5 encrypts the
#    repository with it and there is no way back in without it — including,
#    and especially, on the day this machine is the thing that died.
cat ~/.config/borgmatic/local.env

# 5. Create the repository. `repokey` puts the encrypted key inside the
#    repository itself, so the passphrase from step 4 is the only thing that
#    has to survive independently — with `keyfile` the key would live in
#    ~/.config/borg/keys on this machine, and a dead disk would take the key
#    and the only copy of it at once.
BORG_REPO="$(sed -n 's/^BORG_REPO=//p' ~/.config/borgmatic/local.env)"
BORG_PASSPHRASE="$(sed -n 's/^BORG_PASSPHRASE=//p' ~/.config/borgmatic/local.env)"
export BORG_REPO BORG_PASSPHRASE
borgmatic repo-create --encryption repokey

# 6. The first backup, watched.
backup run

# 7. Nightly from here on.
systemctl --user daemon-reload
systemctl --user enable --now backup.timer
```

`backup.timer` is `OnCalendar=daily` with `Persistent=true`, so a machine that
is switched off at midnight is backed up as soon as it comes back rather than
skipped. It is a **user** timer, so it runs while somebody is logged in;
`loginctl enable-linger $USER` is what makes it run without a session, and is
only worth it on a machine that is left on and logged out.

### What this does and does not protect against

A copy on a disk inside this machine **does not** survive theft, fire or the
whole machine dying. What it does survive is the main NVMe failing and, far
more likely, deleting or overwriting something and noticing months later —
which is what the retention is sized for: two weeks of daily archives, two
months of weekly, a year of monthly.

The way out of that limitation is one entry, not a rewrite. borg pushes to a
remote over SSH, so a second line under `repositories:` —
`ssh://user@host/./name.borg` — adds an offsite copy with the same sources, the
same excludes and the same retention, sending only the chunks the far end does
not already have.

## Per-machine

No tracked file names a home directory, and none names a monitor either — not
in a value and not in a comment. That second half was a claim before it was a
fact: `hyprland.lua` opened with two EDID descriptions, serial numbers included,
on a repository that is public, and five window rules keyed to them matched
nothing on any other machine without ever saying so. What belongs to one machine
stays out of git: `hypr/.config/hypr/outputs.lua`, hand-written and holding
this machine's screens; `hypr/.config/hypr/monitors.lua`,
`niri/.config/niri/monitors.kdl` and `niri/.config/niri/main-monitor.kdl`,
written by `desktop-monitors` or the settings window; and the state files under
`~/.local/state` that the scripts and the shell share — so a value set from a
terminal moves the switch in the settings window, and back.

With none of them the screens still come up, at their preferred mode and
unarranged, and the rules that would pin games or Resolve to the main monitor
apply on the focused one instead. Hyprland's log says so in as many words, which
is the part that was missing.

The installer keeps its own answers there too, in
`~/.local/state/dotfiles-profile`: which compositor, which GPU, which units this
machine wants and which optional packs. Same format as the rest — `key<TAB>value`
per line, sorted — so it diffs, greps and can be edited by hand. A package only
gets a line of its own when it disagrees with its group:

```
compositor        both
gpu.vendor        nvidia
group.gaming      1
pkg.gaming.steam  0
unit.optional     1
```

That is the file `update` reads. Delete it and the next `./install.sh` asks
again from what the machine looks like.

## Keybinds

`SUPER + /` opens the cheatsheet, which lists every binding that carries a
description — including itself.

The keys that open something the theme draws come from the theme: its
`manifest.json` says what it offers, and `desktop-binds` writes the binds for
Hyprland and niri when the theme changes. `desktop-binds list` shows them, and
`desktop-binds set launcher Mod+R` moves one. A key already in use is never
taken over.

## Credits

The mouse cursors are [Bibata](https://github.com/ful1e5/Bibata_Cursor), in the
Material 3 recolouring by
[SakibShahariar](https://github.com/SakibShahariar/material-bibata-cursor) —
28 themes, one per accent family, which is what lets the pointer follow the
wallpaper without rebuilding anything.

The shell's media card and the drawing behind it come from
[end-4/dots-hyprland](https://github.com/end-4/dots-hyprland) — that card, its
seek bar and the wave under it, and nothing else here. It is GPL-3.0, which is
why this repository is — see `LICENSE`.

Every file carrying something of theirs says so at the point it matters, which
is where the detail belongs; `grep -rl dots-hyprland quickshell/` finds them.
