# Source audit — stabilization milestone

## Scope

Audited the uploaded baseline archive `dynamic-island-lab(20261216-095424).zip` and worked in a separate extracted copy. The original archive was not modified. The audit covers the complete source inventory, local imports, QML settings references, popup geometry bindings, JavaScript helpers, SVG assets, service recovery behavior, and current documentation.

This is a static source audit. It does not certify runtime correctness or production readiness.

## Inventory

- 82 QML files.
- 9 JavaScript files.
- 120 SVG assets after adding the missing Settings icon pair.
- 295 `IslandSettings.qml` property declarations after removing unused tokens in this milestone.
- Main entry point: `shell.qml`.
- Main state/geometry controller: `components/Island.qml`.
- Shared popup composition: `components/island/IslandPopupLayer.qml`.
- Morph lifecycle: `components/island/IslandMorphController.qml`.
- Global managers are currently composed in `shell.qml` and are single-instance for the current single-monitor runtime.
- Spotlight command execution and application launching now use shared `CommandManager` and `ApplicationManager` services rather than creating processes in visual components. Command output is consumed incrementally with `SplitParser`; retained output is capped at 32 KiB for stdout and 32 KiB for stderr.

## Confirmed defects fixed

### 1. Popup viewport height used a horizontal inset

Weather, Power and Input viewport height calculations used `*PopupHorizontalInset`, even though that value depends on changing surface width. The vertical viewport must instead subtract the stable `*PopupSideInset`. Dashboard, Spotlight and Calendar already followed that rule.

**Fix:** changed only the Weather, Power and Input viewport height bindings. Their child popup components continue using horizontal inset for horizontal alignment.

### 2. Calculator input parameter shadowed parser function

`Calculator.evaluate(expression)` declared a nested parser function also named `expression`. Function declaration hoisting shadowed the original input parameter, so the calculator did not evaluate the user's text correctly.

**Fix:** renamed the external parameter to `inputText`. The parser grammar remains unchanged. Added executable unit tests for arithmetic precedence, nested parentheses, exponentiation, unary signs, decimal values, invalid input, and division by zero.

### 3. Notification monitor recovery was unbounded

The D-Bus monitor exit handler always restarted a timer. If `dbus-monitor` was missing or failed immediately, the service could retry indefinitely.

**Fix:** recovery is bounded to three attempts with 1/2/4-second backoff. Actual monitor output resets the failure counter. Shutdown stops pending recovery and banner/debounce timers. No periodic polling was introduced.

### 4. Icon glyphs bypassed the icon pack

Calendar navigation, Weather refresh, Spotlight close, Notification dismiss, Dashboard Settings, Keyboard selection and System Tray expansion used text glyphs rather than theme assets.

**Fix:** controls now use theme-aware SVG assets. Added dark and light `settings.svg`. Dark/light icon pairing is statically checked.

## Confirmed obsolete source removed

- `Island.qml`: unused `controlCentreSideInset` property (declaration had no consumers).
- `IslandSettings.qml`: unused `systemTrayExpandFontSize` token after the System Tray arrow switched to SVG.
- `IslandSettings.qml`: semantic alias tokens and component size tokens with no consumers in the current UI (see migration note below).
- `ColorMath.js`: `contrastRatio`, `luminance`, and `linearChannel` were unused as a group; the active `parseHex`, `toHex`, and `blend` helpers remain.

### Configuration-token migration note

Unused tokens were removed only when source-wide reference checks showed no consumer. This keeps the current configuration truthful: changing a token that no component reads would not customize the running UI. New Settings controls should add a token at the same time as the feature that consumes it is implemented.

## Static checks

Run `python3 scripts/validate-static.py` to verify:

- all relative QML directory imports exist;
- SVG assets parse as XML;
- QML IDs are unique within each file;
- `IslandSettings` property/function declarations are unique;
- static `settings.*` references resolve;
- explicit static SVG paths exist;
- dark icon assets have light variants;
- popup vertical viewport height bindings use `*PopupSideInset`, not `*PopupHorizontalInset`;
- JavaScript source parses with Node after removing QML-specific `.pragma`/`.import` directives;
- visual QML components do not declare `Process`, `startDetached()` or `Quickshell.execDetached()` directly.

Unit tests:

```sh
node tests/unit/calculator.test.cjs
node tests/unit/color-math.test.cjs
```

## Not verified

The build environment has no Quickshell executable, `qmllint`, matching Qt QML modules, or active Wayland compositor. Therefore, these have not been verified:

- Quickshell type resolution and runtime bindings;
- startup/reload on Hyprland;
- popup close/rapid-reopen transitions;
- actual DBus monitor recovery on Mako;
- keyboard focus and input masks;
- screenshot/recording and system actions;
- multi-monitor behavior;
- runtime CPU, RAM, GPU and frame-time measurements.

## Architectural debt retained intentionally

The current source is still a single-monitor Quickshell composition, not yet the complete architecture in the master prompt. In particular:

- no independent per-screen Island instance/config context;
- no persistent versioned JSON configuration store;
- no graphical Settings application;
- no configuration migration/profile system;
- no general platform-adapter registry;
- `Island.qml` remains a large coordinator and should be decomposed only after transition tests exist;
- no validated X11 fallback.

These are planned migrations, not completed features. They were not attempted in this stabilization pass because broad changes without a runtime test environment would put the last-known-good UI at risk.
