# ADR-0005 — A theme may have surfaces and options of its own, and the core owns the lock

- **Status:** Accepted
- **Date:** 2026-12-16
- **Type:** Two-way door for the surfaces and the options; one-way in practice for
  who checks the password
- **Extends:** [ADR-0004](0004-the-core-draws-nothing-and-the-settings-are-a-model.md)

## Context

Every theme so far drew the same set of things, so the list of what a theme has to
implement was also the list of what it may. The `mac` theme has three things the
others do not: a dock, widgets on the desktop and a lock screen. It also has choices
that mean nothing anywhere else, such as how much the dock grows.

The problem, without naming a solution: **a theme cannot have anything the others
lack, unless the others draw it too or the core learns about that one theme.**

The lock adds a second problem. It is the only surface where a mistake in a drawing
could let somebody in, or keep the owner out.

## Criteria

Fixed before comparing: genesis and windows need no change; nothing in the core names
a theme; a theme that is missing something is caught by a test and not by a user; and
for the lock, no file of a theme ever holds the password.

## Options considered

**For the surfaces and the options**

1. *Do nothing: every theme draws every surface.* The contract stays one list.
   genesis and windows would each need a dock and widgets nobody asked for, or empty
   files standing in for them.
2. *Let the theme open its own windows from inside its bar.* No change to the core.
   The windows would be out of sight of `Surfaces`, of the per-monitor rules and of
   the tests, and each theme would solve them again.
3. *Optional surfaces and options, declared in the manifest.* The core loads what is
   listed, and shows the options in the settings without knowing what they mean.

**For the lock**

1. *Do nothing.* There was no lock screen, and one was asked for.
2. *Use hyprlock or swaylock.* Mature, and they run in a process of their own, so a
   crash of the shell does not touch them. They draw with their own configuration:
   the approved design is not possible in them, and each theme would need a second
   language to describe its lock.
3. *The theme locks and asks PAM.* The least code, and every theme becomes something
   to audit.
4. *The core locks, reads the keys and asks PAM; the theme draws the state.*

## Decision

Option 3 for the surfaces and the options, option 4 for the lock.

- The manifest's `surfaces` may list `dock`, `desktop` and `lock`, and `shell.qml`
  loads those with `optional:`. What they are *about* stays in the core:
  `DockState`, `DesktopWidgets`, `ShelfState`, `Countdown`.
- The manifest's `options` describes each one: kind, label, default and range.
  The Appearance page draws them with the rows it already has, and
  `Config.themeOptions` keeps the answers per theme.
- `LockState` holds the password and runs PAM's `login` service, which every Arch
  install has, so there is nothing to install under `/etc`. A theme is told how many
  characters there are, never which.
- Locking is by hand, with a shortcut. There is no idle timer and no suspend.

## Consequences

- A theme without a lock has no lock shortcut: `desktop-binds` writes only what the
  manifest lists.
- The lock lives in the shell's process. If the shell dies the compositor keeps the
  session closed, which is what `ext-session-lock` promises, but there is nothing to
  type into until the shell is back. A marker in `$XDG_RUNTIME_DIR` makes it come back
  locked. Getting out of a shell that will not start takes a TTY.
- A wrong password counts for `pam_faillock` like one typed at a TTY: with Arch's
  defaults, three close the account for ten minutes. The lock shows what PAM says.
- `LockFallback.qml` is the one file of the core that draws. A theme whose lock does
  not load would otherwise be a black screen that takes a password in silence.
- The glass of `mac` is a blurred copy of the wallpaper and not a blur of what is
  behind. niri cuts the blur of a layer surface to a rectangle, so round corners would
  show it square. The cost is that a panel over a window shows the wallpaper through it
  and not the window.

## What would reopen this

Shell crashes while locked that happen in daily use: then the lock belongs in a
process of its own. For the glass, a compositor that cuts the blur to the shape of the
surface.
