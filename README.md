<div align="center">

# DynoShell

**A dynamic-island desktop shell for Hyprland, written in QML on [Quickshell](https://quickshell.org).**

A compact island that morphs into a dashboard, Spotlight, control centre, calendar, weather, power menu,
notification centre and a full Settings app, with light and dark themes and an accent that follows your music.

[![CI](https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml/badge.svg)](https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml)
[![License: GPL v3+](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
![Version](https://img.shields.io/badge/version-0.4.0-brightgreen)
![Status](https://img.shields.io/badge/status-stable-brightgreen)
![Hyprland](https://img.shields.io/badge/Hyprland-0.55%2B%20(Lua%20config)-58e1ff)
![Quickshell](https://img.shields.io/badge/Quickshell-0.3.x-6c5ce7)
![Qt](https://img.shields.io/badge/Qt-6.12-41cd52)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
  <img alt="DynoShell: the island with a playing cover, the pill bar, the system dashboard, the notification centre and the weather popup" src="docs/images/hero-light.png">
</picture>

<sub>Screenshots are rendered from the real QML with sample data. See [Status](#status) for what has and has not
been run on a live desktop.</sub>

</div>

## Highlights

- **The island.** A clock and date pill that grows and shrinks smoothly. Hover it and it becomes a rounded box; when a
  player has a track, a cover and a waveform sit on its ends and the cover becomes a rounded square on hover.
- **Colours from your music.** While media plays, every popup and Settings take their accent from the cover art
  (contrast-checked) and glide back to your chosen theme when it stops.
- **Popups for everything.** System dashboard, Spotlight (apps, calculator, commands, arrow-key selection), calendar,
  weather (Open-Meteo, no API key), power menu, emoji and clipboard history, and a Control Centre with Wi-Fi,
  Bluetooth, media, volume and brightness (including external monitors), screenshot, screen recording, Do Not Disturb,
  Caffeine and more.
- **Notifications.** Its own banner and notification centre on top of [Mako](docs/MAKO.md), both inside the island
  (a new notification turns the island into a card; the centre opens out of it like the other popups), with grouping, per-app
  mute, actions and a Do Not Disturb schedule. Lists dissolve softly at the edges when they scroll.
- **A macOS-style lock screen** (on by default, can be turned off): a large clock, your picture, a password field and
  now-playing over a blurred copy of the desktop. While locked the island turns into a round pill with a padlock;
  the shackle snaps shut on lock and pops open on unlock. See [Lock screen](#lock-screen).
- **Workspaces and privacy dots** (after 0.4.0). The open pill shows every workspace that holds a window (the
  focused one as its number, the others as dots), and the island briefly becomes a numbered circle when you switch.
  A slowly blinking red dot means an app is using a microphone; an orange one means DynoShell is recording the screen.
- **76 monochrome OS logos** for the island (Arch, Fedora, Debian, Ubuntu, NixOS, Apple, Windows 11 and many more),
  tinted to match the theme.
- **Light and dark**, over 60 accent themes in eight colour families plus your own custom colour, surface tint, high contrast and a graphite dark style, adjustable sizes, motion and shadows, and a reduced-motion mode.
- **Keyboard shortcuts for every action**, assigned in Settings and applied to Hyprland through `hyprctl eval`
  (Lua config, Hyprland 0.55+).
- **Settings that survive upgrades.** Versioned, migrated, validated, with export/import and named profiles.
  The Settings window uses GNOME-style rounded cards; Ctrl+F searches, Ctrl+Page Down / Ctrl+Page Up change page.
  Long choices are dropdowns, advanced settings fold away, keyboard layouts are reordered by dragging, and Sound &
  Display picks the output and input device and sets the microphone and each app's volume.
- **Light on resources.** No permanent polling: volume follows `pactl subscribe`, brightness is polled slowly and only
  when a backlight exists, and timers and processes stop when nothing needs them.
- **A careful installer.** Interactive or `--yes`, with `--dry-run`, backups, and an uninstaller that lists what it
  leaves behind. Nothing outside DynoShell's own directories changes unless you opt in.

## Gallery

<table>
  <tr>
    <td align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings-light.png" alt="Settings window"></picture><br><sub>Settings</sub></td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/dashboard-dark.png"><img src="docs/images/dashboard-light.png" alt="System dashboard"></picture><br><sub>System dashboard</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/notifications-dark.png"><img src="docs/images/notifications-light.png" alt="Notification centre"></picture><br><sub>Notification centre</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/weather-dark.png"><img src="docs/images/weather-light.png" alt="Weather popup"></picture><br><sub>Weather</sub></td>
  </tr>
</table>

## Status

`0.4.0` is the first **stable** release. It is verified by 56 automated checks (CI runs them all, with none
skipped): static validation, unit tests of the pure JavaScript, headless Qt Quick tests of the real QML against
stand-in services, a test that starts the real `shell.qml`, a lint of every component against the shell's own types,
and a sandboxed installer test. The release is tagged only after the owner's run of the
[live checklist](docs/RELEASE_REPORT.md#live-hyprland-checklist-for-the-owner) on a real Hyprland session.
[docs/RELEASE_REPORT.md](docs/RELEASE_REPORT.md) lists exactly what was tested and at which level. Please report
anything that goes wrong.

Developed on CachyOS (Arch). Other distributions are untested; see [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

## Requirements

| Required | Notes |
|---|---|
| Hyprland **0.55+** with the **Lua** config (`hyprland.lua`) | `hyprlang` configs are not supported |
| Quickshell **0.3.x** on Qt **6.12** | provides the `qs` command |
| A Wayland session | one island on the primary screen; multi-monitor is not implemented yet |

Everything else is optional and only disables the feature that needs it (Mako for notifications, `grim` and
`wf-recorder` for screenshots and recording, `wpctl` and `brightnessctl` for the sliders, `cliphist` for clipboard
history, and so on). Run `scripts/check-dependencies.sh` for a report; it installs nothing.

## Install

```sh
git clone https://github.com/falaaaaaaafel/dynoshell.git
cd dynoshell

scripts/check-dependencies.sh      # report only
scripts/install.sh --dry-run       # shows what would happen, changes nothing
scripts/install.sh                 # installs to ~/.config/quickshell/dynoshell
```

Start it with `qs -c dynoshell --no-duplicate`, or run it straight from the checkout with
`qs --path "$PWD" --no-duplicate`. To remove it again: `scripts/uninstall.sh`.

### Update

`qs -c dynoshell` runs the installed copy in `~/.config/quickshell/dynoshell`, not the checkout, so `git pull` alone
changes nothing that runs. Pull, install again (your settings are kept and the previous install is backed up), then
restart DynoShell:

```sh
cd dynoshell
git pull
scripts/install.sh --yes
qs kill -c dynoshell; hyprctl eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
```

`--yes` only skips the questions; it never adds the optional extras (autostart, Mako, `hyprland.lua`) unless you pass
their options.

`scripts/install.sh --help` lists the opt-in extras (`--autostart`, `--mako`, `--add-to-hyprland`, `--yes`). Details are
in [Run](#run) below.

## Documentation

| | |
|---|---|
| [Architecture](docs/ARCHITECTURE.md) | responsibilities, popup lifecycle, invariants |
| [Testing](docs/TESTING.md) | what each check proves, and what needs a live session |
| [Mako integration](docs/MAKO.md) | notification setup |
| [Compatibility](docs/COMPATIBILITY.md) | supported and untested systems, minimum versions |
| [Roadmap](docs/ROADMAP.md) | feature status and what comes next |
| [Release report](docs/RELEASE_REPORT.md) | what was tested, at which level, and the live checklist |
| [Changelog](CHANGELOG.md) | what changed in each version |

## Contributing

Bug reports and live-session test results are the most useful help right now. Please read
[CONTRIBUTING.md](CONTRIBUTING.md) first; it explains how to run the tests and what a good report contains.
Security issues: see [SECURITY.md](SECURITY.md).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE) and [NOTICE](NOTICE) for bundled third-party material (OS logos from Simple
Icons and Font Logos; each logo is a trademark of its owner and only identifies the operating system).

---

## Run

Installed with the interactive installer or run from a checkout (see [Install](#install)). The installer copies the shell
(without tests and development files), keeps a timestamped backup of the previous install and carries your `settings.json`
over. Only if you agree (or pass the option) does it also write `~/.config/dynoshell/autostart.lua`, append the DynoShell
sections to your Mako config (backup kept) and add one `dofile` line to `hyprland.lua` (backup kept).

`MacTahoe-blue` (see `//@ pragma IconTheme` in `shell.qml`) is a **system** icon theme used for tray and application
icons. It is not bundled; install it from your distribution or change the pragma.

## Control from the command line

DynoShell is controlled through Quickshell's IPC. **Always name the instance**: a bare `qs ipc call ...` talks to
the default config, which is not DynoShell. Installed copy: `qs -c dynoshell ...`; running from a checkout:
`qs -p /path/to/dynoshell ...`.

```sh
qs -c dynoshell ipc call island toggle spotlight
qs -c dynoshell ipc call island toggle control-centre
qs -c dynoshell ipc call island close
qs -c dynoshell ipc call toggles caffeine        # also: dnd, screenshot, recording, darkmode
qs -c dynoshell ipc call lock lock               # lock the screen (hyprlock while the lock screen is off)
```

In Spotlight, Up and Down select a result (active after the first press); Enter opens the selected one.

Popup names: `dashboard`, `spotlight`, `calendar`, `weather`, `power`, `input`, `control-centre`.

### Keyboard shortcuts (Hyprland with a Lua config)

DynoShell supports the Lua configuration of Hyprland 0.55+ only (`~/.config/hypr/hyprland.lua`).
**Settings > Keyboard** assigns a shortcut to each action (click the field and press the keys). The shell then

1. binds it in the running Hyprland with `hyprctl eval 'hl.bind(...)'` (and re-applies all of them after a
   `hyprctl reload`), and
2. writes `~/.config/dynoshell/keybinds.lua` (`$XDG_CONFIG_HOME` is honoured).

To keep the shortcuts after a restart, add one line to `hyprland.lua`:

```lua
dofile(os.getenv("HOME") .. "/.config/dynoshell/keybinds.lua")
```

The shell also starts with Hyprland if you add it there:

```lua
hl.on("hyprland.start", function () hl.exec_cmd("qs -c dynoshell --no-duplicate") end)
```

(Check the exact event and function names against the Hyprland wiki for your version; they changed during the
0.5x series.) If Hyprland rejects a shortcut or does not answer, the Settings page shows the error with a **Try again**
button and the shortcut stays saved. A shortcut needs SUPER, CTRL or ALT. While a shortcut field listens, DynoShell
pauses Hyprland's own shortcuts (an empty submap called `dynoshell-capture`), so keys that Hyprland uses reach the
field; Escape cancels, and Hyprland leaves the pause by itself after 30 seconds if DynoShell stops. You can also type a
shortcut, for example `SUPER+space`, and press Enter. If another action or your own Hyprland config already uses the
keys, DynoShell asks before it takes them; taking keys from your config turns that Hyprland shortcut off while
DynoShell uses them (a Hyprland reload brings it back once DynoShell no longer does).

## Notifications (Mako)

DynoShell draws its own banner and notification centre from what Mako currently holds. To stop Mako drawing a second banner, append
`config/mako-dynoshell.conf` to your Mako config; see [docs/MAKO.md](docs/MAKO.md).

## Lock screen

*Settings > Lock Screen > Use DynoShell lock screen* (on by default; a settings file that already turned it off
keeps it off). While it is on, locking (Control Centre > Lock, the "Lock screen" shortcut, `ipc call lock lock`)
uses DynoShell's lock screen; turned off, it runs `hyprlock` as before. No key is bound by itself, so a SUPER+L that
your `hyprland.lua` gives to another locker keeps working. To lock with a key, choose one on the same page or in
Settings > Keyboard (for example SUPER+L, after removing that key from `hyprland.lua` if it is bound there; two binds
on one key would start two lock programs).

While it is on, DynoShell locks the screen itself:

- The lock is Wayland's session lock (`ext-session-lock-v1`, through Quickshell's `WlSessionLock`): while it holds,
  no window is shown or gets input, on every screen.
- Your normal login password is checked by the system (PAM, the `login` configuration in `/etc/pam.d`). The typed
  text goes straight to PAM: it is never stored, logged or put on a command line. Several wrong passwords in a row may
  make the system pause attempts (for example `pam_faillock`); the lock screen then shows the system's message.
- The picture is `~/.face` if it exists, otherwise your initials. The full name comes from `getent passwd`.
- Sleep, Restart and Shut Down ask for confirmation first. There is no IPC command to unlock: only the password does.

**If DynoShell stops while the screen is locked**, the screen stays locked (that is the point of a session lock) and
Hyprland shows its own warning. Before locking, DynoShell turns on Hyprland's `misc:allow_session_lock_restore` and
writes `$XDG_RUNTIME_DIR/dynoshell-lock-state`, so a restarted DynoShell locks again at once and asks for the
password. To restart it: press Ctrl+Alt+F3, log in, run

```sh
hyprctl --instance 0 eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
```

and go back to your desktop with Ctrl+Alt+F1 (or the number it was on).

## Clipboard history and privacy

*Settings > Control Centre > Record clipboard history* (on by default) runs two `wl-paste --watch` processes that
hand every copy (text and images) to `cliphist`, which stores it **unencrypted** in your cache directory. Copies
that a password manager marks with the `x-kde-passwordManagerHint` type are never stored. If you already run your
own `wl-paste --watch cliphist store` (for example from `hyprland.lua`), DynoShell notices and does not start a
second one. Turn the switch off to stop recording; use the Clear button in the Input popup to delete history.

## Idle HUD and mini media

The idle Island shows a level bar when volume or brightness changes. While a media player has a track (playing or
paused) the idle surface grows to show a round cover on its left end and a waveform on its right end, with the usual
clock in between (hovering shows the same layout, scaled). The pill module gets the cover and the waveform on its ends.
The gap between the cover and the surface edge is *Cover padding* in Settings. When *Colours from the artwork* is on,
the pill-module and dashboard content colours glide to an accent taken from the current artwork. All of this can be
switched off in *Settings > Island*.

## Preferences

Preferences edited in the Settings window are saved (debounced, atomic) to
`~/.config/dynoshell/settings.json` (`$XDG_CONFIG_HOME` is honoured), outside the install directory, so upgrades
never touch them. `scripts/install.sh` copies a `settings.json` from an older install location once. The file is
versioned (`schemaVersion`), migrated and validated on load; values out of range are clamped to their default.
*Settings > Backup & Reset* resets to defaults, exports/imports a settings file (profiles are not part of it) and keeps named profiles.

## Project map

```text
shell.qml                     Composition root: windows, services, persisted preferences
IslandSettings.qml            Design tokens + layout/motion/colour configuration + system command definitions
components/Island.qml         Island state: which popup is open, target geometry, close timing
components/island/            Surface, popup layer, hover layer, morph controller
components/idle|pill|tray|notifications/   Compact-bar content
components/popup/             One file per popup (+ controlCentre/, input/ sub-components)
components/settings/          Settings window
components/services/          All OS access (processes, D-Bus, Quickshell service APIs)
components/theme|animations/  Palettes, colour maths, motion tokens and behaviours
components/data|layout/       Pure JavaScript (calculator, logo catalogue, layout maths, emoji data)
assets/icons/ (+ light/)      UI icons, dark and light variants
assets/os-logos/              Selectable distribution logos (see NOTICE.md there)
scripts/                      install, uninstall, dependency report, static validator, test runner
tests/unit/                   Node tests for the pure JavaScript modules
tests/harness/                Headless Qt Quick regression harness for the Island state machine
docs/                         Architecture, testing, compatibility, roadmap, audit
```

## Checks

```sh
scripts/run-tests.sh
```

Runs the static validator, the Node unit tests, a syntax check of every shell script and (when PySide6 is
available) the headless harness. It does **not** start Quickshell: see [docs/TESTING.md](docs/TESTING.md)
for what is and is not covered.

## Known limitations

- One Island for the primary screen; no per-monitor instances or hot-plug handling.
- Hyprland with the **Lua config** only (0.55+); notifications are Mako-oriented.
- Weather uses the public Open-Meteo API (no key); it needs network access.
