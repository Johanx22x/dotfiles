# mac

A desktop in the manner of macOS: a menu bar with a notch, a dock, widgets on the
wallpaper and a lock screen. The colours are the scheme's, like in every theme.

What a theme is, and which half of each thing is the core's, is in
`themes/genesis/README.md`. This file is only what is particular to this one.

## What it has that the others do not

Listed under `surfaces` in `manifest.json`, and explained in
`docs/adr/0005-a-theme-may-have-surfaces-of-its-own-and-the-core-owns-the-lock.md`.

| Surface | Drawn in | What it is about lives in |
| --- | --- | --- |
| Dock | `dock/` | `modules/dock/DockState.qml` |
| Widgets | `desktop/` | `modules/desktop/DesktopWidgets.qml` |
| Lock screen | `lock/` | `modules/lock/LockState.qml` |

Its choices (the glass, the dock, the size of the widgets) are the `options` of the
manifest, and show up by themselves under Settings, Appearance.

## Rules of the house

- **The notch only says things.** It takes no click, no hover and no wheel. Everything
  that can be pressed is in the control centre.
- **Glass is `components/Glass.qml`.** It shows a blurred copy of the wallpaper, so it
  has to be told where on the screen it is. It does not blur windows.
- **A widget is drawn for a 128 px cell.** The frame scales the whole of it, so the size
  option grows the contents with the box.
- **Nothing is drawn or read under a full-screen window.**

## Adding a widget

1. Its kind and sizes in `modules/desktop/DesktopWidgets.qml`.
2. A file here, `desktop/<Kind>Widget.qml`, on top of `Widget`. The frame finds it by
   that name.
3. Its symbol in `desktop/Gallery.qml`.

## The typeface

Inter, from `packages/optional/fonts.txt`. Without it fontconfig picks another sans
serif: the theme works, with different widths.
