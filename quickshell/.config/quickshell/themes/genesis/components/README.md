# The four pieces a theme draws for the core

Some things on the desktop are mostly behaviour: where a popout opens and what closes
it, which part of a scrollbar answers a click, when a notification goes away. The core
keeps those and asks the theme for the pixels. There are four, and each one is a file in
the core's `components/` and a file of the same name here.

| Piece | The core's part | The theme's part |
|---|---|---|
| `Popout` | The window, its input mask, which screen, what closes it | The panel and its frame |
| `ScrollBar` | Where the thumb is, dragging, the area that takes the click | The pill |
| `Tooltip` | Where the note goes and when it shows | The box and its text |
| `NotificationCard` | Dismissing, expanding, how long it stays | The whole card |

**Everything else a theme puts on screen is its own.** Buttons, sliders, menus and the
rest live in `../widgets/`, are used by this theme's files and by nobody else, and no
other theme has to have them. What such a widget needs to *do* is in the core, with
nothing drawn: `HoldRepeat` for a button that repeats, `SliderValue` for a slider,
`MenuModel` for the menu of a tray icon, `ScrollList` for a list that scrolls properly.

## How it works

The core's file finds the theme's with `Themes.surface("components/Popout.qml")`, loads
it in a `Loader` and hands itself over as `row`:

```qml
Rectangle {
    id: root

    required property Popout row

    implicitWidth: ...
}
```

`tests/theme-interface.py` reads the list of pieces out of those calls, so a fifth one
makes every theme that lacks it fail. There is no fallback: a theme without a piece shows
nothing where it should be.

## The rules

The numbers are the ones the code and the tests use.

### 1. Declare `row` as `required`, with its type

`required property Popout row`, never `property var row`. With the type, a misspelt
`row.something` is a warning and `tests/qml-lint.sh` fails on it. With `var` it is
`undefined` on somebody's desktop.

**Inside a delegate the check stops.** A `Repeater`'s delegate, or a component inline in
a `Loader`, reads `root.row` without being checked. Bind what it needs to a property of
the file's root and read that.

`Popout` in that line is the core's and not this file, because `import qs.components`
wins over the directory the file is in. Do not drop the import.

### 2. Report `implicitHeight`, and no width that comes back round

The core sizes a piece from what the theme reports. If what is reported was worked out
from the size that was given, that is a loop. A height is safe in all four. A width is
fine when it comes from the content: `Popout` and `Tooltip` need one, and `Tooltip` gets
its limit from `row.maxWidth` and not from its own width.

`ScrollBar` is the exception. Its `implicitHeight` is the shortest the thumb may get and
not the height of the bar, which is as tall as the list.

### 3. Retired

It forbade naming a property `label`, `title` or `glyph`, because the settings search
walked what was on screen and would find a row twice. It reads the settings model now.

### 4. Read `row`, never write to it

To change something, call the function for it: `row.toggleExpanded()`, not
`row.expanded = true`. Writing from here breaks the binding on the other side, and the
card stops following its own state. `tests/theme-seam.py` fails on a write.

### 5. Colours come from `Theme` and glyphs from `Icons`

Both are in `import qs`. A colour written by hand is one that does not change when the
scheme does.

### 6. `enabled` arrives by itself, and the dimming does not

A `MouseArea` in here is disabled when the core's side is. Drawing it dimmed is this
file's job: `opacity: root.enabled ? 1 : 0.4`, against the file's own `enabled`.

### 7. Keep the promises that are an absence

- **`ScrollBar` has no `MouseArea`.** The core's is wider than the pill on purpose, and
  one in here would sit on top of it.
- **A click on a notification is `row.dismiss()`.** `expire()` tells the application that
  it went away on its own, and some answer by sending it again.

`tests/theme-seam.py` checks both. It cannot check that the whole card takes the click.

## Adding one

Ask first whether it is one. A piece belongs here only if it has behaviour that every
theme should share *and* that cannot be handed over without a window or a pointer area
around it. If the behaviour can be given to the theme as an object with nothing to draw,
as with `SliderValue`, do that and let the theme write its own widget.
