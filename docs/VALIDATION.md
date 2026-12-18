# Validation record — stabilization milestone

## Automated checks run in the build environment

- Archive integrity: source ZIP passed `zipfile.testzip()`.
- Source inventory: 82 QML, 9 JavaScript and 120 SVG files in this milestone.
- Local QML directory imports: resolved by `scripts/validate-static.py`.
- IslandSettings member references: no unresolved static member names found by the project checker.
- Duplicate QML ids: none found by the project checker.
- Duplicate IslandSettings property/function declarations: none found by the project checker.
- SVG XML parsing: all tracked SVGs parsed successfully.
- Dark/light icon pairing: 60 dark assets and 60 matching light variants.
- Calculator unit tests: 11 valid expressions and 6 invalid expressions passed.
- ColorMath unit tests: 6 color-blending cases passed.
- Service/UI boundary check: no direct `Process`, `startDetached()` or `Quickshell.execDetached()` calls remain in visual component directories.
- Spotlight command output is streamed with Quickshell `SplitParser` and retained output is capped at 32 KiB per stream.
- Dynamic `generalIconSource`, `inputIconSource` and `controlCentreAssetIconSource` calls resolve to built-in dark and light SVG assets.
- Exactly one shared `CommandManager`, `ApplicationManager` and `SystemActionsManager` is composed in `shell.qml`.
- Installer/upgrade/uninstaller sandbox test: passed using a temporary fake `qs` executable and temporary XDG directories; no real user configuration was modified.

## Confirmed code corrections in this milestone

1. Weather, Power and Input popup viewport heights now use vertical `*PopupSideInset` values. Their child surface still receives horizontal `*PopupHorizontalInset` for left/right positioning.
2. `Calculator.evaluate()` no longer shadows its input parameter with its nested parser function. Unit tests exercise arithmetic precedence, parentheses, exponentiation, unary signs, decimals, invalid tokens and division by zero.
3. Notification D-Bus monitor recovery is bounded to three attempts with exponential delay. Monitor output resets the failure count. This avoids an unbounded restart loop if `dbus-monitor` is missing or repeatedly fails.
4. Existing glyph icons in Calendar, Weather, Spotlight, Notification Centre, Dashboard, Keyboard layout and System Tray controls now use theme-aware SVG assets. Dark/light settings gear icons were added.
5. Process execution and application launch were moved from Spotlight/Dashboard visual code into shared application/system services.

## Not run or blocked in this environment

- Successful `qs` runtime launch (attempted; blocked as described below).
- `qmllint` or Qt Creator QML language-server validation.
- Hyprland compositor tests.
- Interactive popup, focus, mask, notification and system-service integration tests.
- Multi-monitor and hot-plug tests.
- CPU/RAM/GPU/frame-time benchmarks.
- Installation, upgrade and uninstallation on a target distribution.

The environment has Quickshell 0.3.2, but the process cannot access Wayland or `/run/user/1000` in this execution sandbox. `hyprctl` also cannot connect to a compositor socket. Quickshell reports its build uses Qt 6.12.0 while the installed system has Qt 6.12.1. Therefore, no successful runtime or performance result is claimed. Quickshell 0.3.2 `SplitParser` and `Process` APIs were checked against the official documentation; `SplitParser` supports an empty delimiter for arbitrary read chunks. <https://quickshell.org/docs/v0.3.2/types/Quickshell.Io/SplitParser/>
# Validation update: Idle hover layout

- Changed the expanded Idle content to a centered horizontal OS logo and clock row with the locale-formatted date below it in uppercase.
- Expanded surface height now includes both content rows, date spacing and the configured hover scale.
- Idle hover width is calculated from the expanded content even while compact, keeping its input region stable as the date appears.
- Dependency-free static checks and existing JavaScript unit tests passed after this change.
- A Quickshell 0.3.2 launch was attempted. This environment blocks access to the Wayland display and `/run/user/1000`, so QML runtime validation could not start. The installed binary also reports it was built against Qt 6.12.0 while Qt 6.12.1 is installed.
- This change does not close the documented release blockers for graphical Settings, persistent configuration, global keybindings, multi-monitor support, or full compositor integration testing.

