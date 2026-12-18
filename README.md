# DynoShell

A [Quickshell](https://quickshell.org) (QML) desktop shell with a compact "island" bar, popups
(dashboard, spotlight, calendar, weather, power, input, control centre), a notification centre and a
built-in Settings window.

- **Target:** Linux Wayland with Hyprland (developed on CachyOS).
- **Baseline:** Quickshell 0.3.x built against Qt 6.12.x.
- **Status:** `0.3.0-beta.1`, a single-monitor shell that has been tested with unit tests, mocks and a sandboxed installer but **not yet on a live Hyprland session**; not a production release. See [docs/ROADMAP.md](docs/ROADMAP.md).

## Run

```sh
qs --path "$PWD" --no-duplicate
```

or install it with the interactive installer:

```sh
scripts/check-dependencies.sh   # report only, installs nothing
scripts/install.sh              # -> ~/.config/quickshell/dynoshell (asks before anything else)
scripts/install.sh --help       # --yes, --autostart, --mako, --add-to-hyprland, --dry-run, --no-color, --ascii
```

The installer copies the shell (without tests and development files), keeps a timestamped backup of the previous
install and carries your `settings.json` over. Only if you agree (or pass the option) does it also write
`~/.config/dynoshell/autostart.lua`, append the DynoShell sections to your Mako config (backup kept) and add one
`dofile` line to `hyprland.lua` (backup kept). Without a terminal or with `--yes` it does none of those unless asked.
Start it by hand with `qs -c dynoshell --no-duplicate`. `scripts/uninstall.sh` moves the install to a backup and
lists what it leaves behind.

`MacTahoe-blue` (see `//@ pragma IconTheme` in `shell.qml`) is a **system** icon theme used for tray and
application icons. It is not bundled; install it from your distribution or change the pragma.

## Control from the command line

DynoShell is controlled through Quickshell's IPC. **Always name the instance**: a bare `qs ipc call ...` talks to
the default config, which is not DynoShell. Installed copy: `qs -c dynoshell ...`; running from a checkout:
`qs -p /path/to/dynoshell ...`.

```sh
qs -c dynoshell ipc call island toggle spotlight
qs -c dynoshell ipc call island toggle control-centre
qs -c dynoshell ipc call island close
qs -c dynoshell ipc call toggles caffeine        # also: dnd, screenshot, recording, darkmode
```

In Spotlight, Up and Down select a result (active after the first press); Enter opens the selected one.

Popup names: `dashboard`, `spotlight`, `calendar`, `weather`, `power`, `input`, `control-centre`.

### Keyboard shortcuts (Hyprland with a Lua config)

DynoShell supports the Lua configuration of Hyprland 0.55+ only (`~/.config/hypr/hyprland.lua`).
**Settings > Keybindings** assigns a shortcut to each action (click the field and press the keys). The shell then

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
0.5x series.) If Hyprland rejects a shortcut, the Settings page says so and the shortcut stays saved.

## Notifications (Mako)

DynoShell draws its own banner and notification centre from what Mako currently holds. To stop Mako drawing a second banner, append
`config/mako-dynoshell.conf` to your Mako config; see [docs/MAKO.md](docs/MAKO.md).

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
switched off in *Settings > Idle & Layout*.

## Preferences

Preferences edited in the Settings window are saved (debounced, atomic) to
`~/.config/dynoshell/settings.json` (`$XDG_CONFIG_HOME` is honoured), outside the install directory, so upgrades
never touch them. `scripts/install.sh` copies a `settings.json` from an older install location once. The file is
versioned (`schemaVersion`), migrated and validated on load; values out of range are clamped to their default.
*Settings > Configuration* resets to defaults, exports/imports a settings file (profiles are not part of it) and keeps named profiles.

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

## Documentation

- [Architecture](docs/ARCHITECTURE.md) — responsibilities, popup lifecycle, invariants
- [Testing](docs/TESTING.md) — what each check proves and what still needs the real shell
- [Mako integration](docs/MAKO.md)
- [Compatibility](docs/COMPATIBILITY.md)
- [Roadmap](docs/ROADMAP.md) — feature status and recommended additions
- [Audit 2026-12-18](docs/AUDIT.md) — what was removed, fixed and restructured, with evidence
- [Changelog](CHANGELOG.md)

## Known limitations

- One Island for the primary screen; no per-monitor instances or hot-plug handling.
- Hyprland with the **Lua config** only (0.55+); notifications are Mako-oriented.
- Weather uses the public Open-Meteo API (no key); it needs network access.
