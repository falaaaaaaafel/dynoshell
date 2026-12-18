# DynoShell

A [Quickshell](https://quickshell.org) (QML) desktop shell with a compact "island" bar, popups
(dashboard, spotlight, calendar, weather, power, input, control centre), a notification centre and a
built-in Settings window.

- **Target:** Linux Wayland with Hyprland (developed on CachyOS).
- **Baseline:** Quickshell 0.3.x built against Qt 6.12.x.
- **Status:** a runnable single-monitor shell, **not** a production release. See [docs/ROADMAP.md](docs/ROADMAP.md).

## Run

```sh
qs --path "$PWD" --no-duplicate
```

or install it (keeps a timestamped backup of the previous install and carries your `settings.json` over):

```sh
scripts/check-dependencies.sh   # report only, installs nothing
scripts/install.sh              # -> ~/.config/quickshell/dynoshell
```

`MacTahoe-blue` (see `//@ pragma IconTheme` in `shell.qml`) is a **system** icon theme used for tray and
application icons. It is not bundled; install it from your distribution or change the pragma.

## Control from the command line

Bind shell actions in Hyprland through Quickshell's IPC:

```text
bind = SUPER, space, exec, qs ipc call island toggle spotlight
bind = SUPER, C, exec, qs ipc call island toggle control-centre
qs ipc call island close
qs ipc call toggles caffeine        # also: dnd, screenshot, recording
```

Popup names: `dashboard`, `spotlight`, `calendar`, `weather`, `power`, `input`, `control-centre`. Toggles:
`dnd`, `caffeine`, `screenshot`, `recording`, `darkmode`. If more than one shell instance runs, add `--newest` or
`--pid`; see `qs ipc --help`.

You do not have to write these binds by hand: **Settings > Keybindings** assigns a shortcut to each action
(click the field and press the keys), applies it to the running Hyprland with `hyprctl keyword bind` and writes
`~/.config/dynoshell/keybinds.conf`. Add `source = ~/.config/dynoshell/keybinds.conf` to `hyprland.conf` to keep
them after a reload.

## Notifications (Mako)

DynoShell draws its own banner and history from Mako. To stop Mako drawing a second banner, append
`config/mako-dynoshell.conf` to your Mako config; see [docs/MAKO.md](docs/MAKO.md).

## Idle HUD and mini media

The idle Island shows a level bar when volume or brightness changes and a mini media display when a new track
starts. Both can be switched off in *Settings > Idle & Layout*.

## Preferences

Preferences edited in the Settings window are saved (debounced, atomic) to
`~/.config/dynoshell/settings.json` (`$XDG_CONFIG_HOME` is honoured), outside the install directory, so upgrades
never touch them. `scripts/install.sh` copies a `settings.json` from an older install location once. The file is
versioned (`schemaVersion`), migrated and validated on load; values out of range are clamped to their default.
*Settings > Configuration* resets to defaults, exports/imports a file and keeps named profiles.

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
- Hyprland-oriented (`hyprctl`, `hyprlock`); notifications are Mako-oriented.
- Weather uses the public Open-Meteo API (no key); it needs network access.
