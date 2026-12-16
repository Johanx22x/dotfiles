# ADR-0004 — The core draws nothing: the settings are a model, and the theme says which shortcuts exist

- **Status:** Accepted
- **Date:** 2026-12-16
- **Type:** One-way door in practice — every settings page and every theme is
  written against it
- **Extends:** [ADR-0001](0001-split-the-desktop-into-a-host-a-theme-and-a-scheme.md)

## Context

ADR-0001 put a theme in charge of how the desktop looks, and stopped short of the
settings window. Its pages stayed in the core and were made of rows the core laid
out, with the theme drawing the inside of each row. So the window, the spacing and
the order of everything in it were the same in every theme, and a theme that wanted
a different settings window could not have one.

The shortcuts had the opposite problem. The compositors' configs named every panel
of the shell, so a key existed whether or not the theme on screen had anything for
it to open, and a theme with a panel of its own had nowhere to put a key.

What was wanted, in one sentence: **the core is the framework — what there is, what
it does, what can be configured — and everything on screen is the theme's.** No
window, and nothing inside one, is drawn by default.

## Options considered

**For the settings**

1. *Leave the rows in the core and let the theme draw more of each.* Cheapest, and
   it never gets there: whoever places the rows has designed the window.
2. *Give each theme its own pages.* Complete freedom, and every setting written once
   per theme. The pages are some 10,000 lines of what can be changed and what
   happens when it is; a setting added to one theme would be missing from the rest.
3. *Make the pages a model.* A page says "a switch, called this, on when that", with
   no geometry. The theme walks the model and draws each kind of thing as it likes.

**For the shortcuts**

1. *A fixed list in the core, with a theme marking what it lacks.* Awkward exactly
   where a theme is most itself: a panel nobody else has would need a change in the
   core before it could have a key.
2. *The theme declares its actions, and the binds are generated from that.* The
   shape editors use for extensions, where the extension declares its commands and
   suggested keys and the host resolves them.

## Decision

Option 3 for the settings and option 2 for the shortcuts.

- `modules/settings/model/` has one small type per kind of row, with no size, colour
  or position in it. The pages are made of those, `SettingsModel` holds them and
  answers the search, and `themes/<name>/settings/` draws the window.
- A theme's `manifest.json` lists its `actions`. `desktop-binds` writes the binds
  for the compositor that is running whenever the theme changes. What the theme does
  not list has no key, and a key the user's own config has taken is never taken back.
- There is no default drawing. A theme without a drawing for some kind of row fails
  `tests/theme-interface.py`; the core does not fill in for it.

## Consequences

- A theme has to draw all 21 kinds of row, which is more work than before to write
  one from nothing. `tests/fixtures/theme-probe` shows the least that can be: one
  file for all of them.
- A new setting is written once and is in every theme. A new *kind* of row has to be
  drawn by every theme, and the test says which ones are missing.
- A page can no longer do something special with its own layout. Where one did, the
  special thing became a kind: the map of the monitors is `MonitorMap`.
- The search reads the model instead of walking what is on screen, so what a theme
  happens to call its properties can no longer put a row in it twice.

## What would reopen this

A settings page whose content cannot be said without saying how it looks. One such
page is a new kind of row; several would mean the model is the wrong shape.
