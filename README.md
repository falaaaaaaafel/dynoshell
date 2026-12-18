# Morph Shell / Dynamic Island

Morph Shell is a Quickshell/QML desktop-shell project with a compact Dynamic Island interface, modular popup components, system integrations, and a centralized visual/motion configuration.

This repository is a **stabilization and architecture-preparation build**, not yet a production release. The existing shell is preserved while confirmed correctness defects, static validation, recovery behavior, and project documentation are improved.

## Current baseline

- Primary target: Linux Wayland with Hyprland.
- Runtime baseline used by the source: Quickshell 0.3.x / Qt 6.12.x.
- Entry point: `shell.qml`.
- Main configuration object: `IslandSettings.qml`.
- The current runtime is still a single-shell composition. Full independent multi-monitor instances are not implemented yet.
- `IslandSettings.qml` is still a source-level configuration object. A persistent graphical Settings application is not implemented yet.

## Run

From the extracted project directory:

```sh
qs --path "$PWD" --no-duplicate
```

For the existing user installation, the historical path is:

```sh
qs --path "$HOME/.config/quickshell/dynamic-island-lab" --no-duplicate
```

Do not overwrite a working configuration without a backup. The installer script creates a timestamped backup before replacing the target directory.

## Project map

```text
shell.qml                         Composition root / primary panel
IslandSettings.qml                Central appearance, geometry, motion tokens
components/Island.qml             Island state and geometry orchestration
components/island/                Surface, popup layer, hover and morph controllers
components/idle/                  Idle logo, clock and date
components/pill/                  Pill modules and indicators
components/popup/                 Calendar, weather, power, dashboard, spotlight,
                                  control centre, input and notification UI
components/services/              Shared system, command and application services/managers
components/animations/            Shared animation behaviors and configuration
components/theme/                 Palette and color calculation
components/tray/                  System tray UI
components/notifications/         Notification pill and banner
assets/icons/                     Dark icon assets
assets/icons/light/               Light icon variants
scripts/                          Safe install, dependency and static checks
tests/unit/                       Small executable JavaScript tests
docs/                             Architecture, compatibility and rebuild status
```

## Validation

Run the dependency-free static checks:

```sh
scripts/run-tests.sh
```

These checks validate relative imports, SVG XML, duplicate QML ids, duplicate settings declarations, known settings references, Calculator and color-math behavior, and service/UI command boundaries. They do **not** replace `qmllint`, QML language-server checks, or a runtime test.

If `qmllint` is available on the target machine, also run it against the project. Then launch the shell and inspect the Quickshell log for runtime binding/type errors.

## Dependencies and platform notes

Run:

```sh
scripts/check-dependencies.sh
```

The script reports detected commands and optional integrations. It does not install packages or modify the system. Some features depend on optional desktop services such as Mako, NetworkManager, BlueZ, PipeWire, UPower, MPRIS, `dbus-monitor`, `lspci`, and desktop entry metadata.

See:

- [Architecture](docs/ARCHITECTURE.md)
- [Feature and rebuild status](docs/REBUILD_PLAN.md)
- [Compatibility matrix](docs/COMPATIBILITY.md)
- [Validation record](docs/VALIDATION.md)

## Important limitations

The following are still future milestones and must not be advertised as complete:

- Graphical macOS-inspired Settings application.
- Persistent versioned JSON settings store, migrations, import/export and profiles.
- Full multi-monitor instance/state isolation and hot-plug handling.
- Complete compositor/platform adapter layer for non-Hyprland Wayland compositors.
- Validated X11 fallback.
- Runtime performance benchmark and compatibility test matrix.
- Full installer/uninstaller verification on each supported distribution.

The current project is kept runnable as a single-monitor Hyprland-oriented shell while these larger migrations are designed and tested incrementally.
