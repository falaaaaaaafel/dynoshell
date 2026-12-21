# Audit — 2026-12-18

Scope: the whole source tree (QML, JavaScript, scripts, assets, documentation) as delivered in
`dynamic-island-lab.tar.xz`. Requested outcome: remove unneeded files, fix the architecture, remove obsolete
code, and report which features should be added (the last part is in [ROADMAP.md](ROADMAP.md)).

## How it was checked

- Every removal was preceded by a reference search; "dead" means *exactly one reference (its own declaration)*
  across all QML/JS, after excluding comments and strings. Handlers, `Connections` holders and members that are
  unwired-but-intentional were kept (listed below).
- A real `qmllint` (Qt 6.12.1, via PySide6) was run on the original and on every later state; the set of
  warning kinds could only shrink.
- A headless Qt Quick harness ([TESTING.md](TESTING.md)) instantiated the real `Island`, `IslandSettings` and
  popups and compared the **original** code with each later state on 223 scripted steps.
- No Quickshell runtime exists in the audit environment, so nothing that depends on Quickshell types, a
  compositor, or real input was run. See *Limits*.

## Size

| | Original | Now |
|---|---|---|
| Files | 11,887 | 304 (30 of them are new tests and harness files) |
| Size (apparent / on disk) | 29 MB / 63 MB | 1.7 MB / 2.7 MB |
| QML + JS lines (incl. 24k lines of emoji data) | 48,425 | 47,806 |

## Removed files

| What | Why |
|---|---|
| `MacTahoe-icon-theme/` (11,642 files, ~60 MB) | Vendored copy of a third-party GPL-3.0 icon theme. Only 41 of its SVGs were used, and only as OS logos. Those 41 (self-contained, ~356 KiB) now live in `assets/os-logos/` with provenance in `NOTICE.md`; `OsLogoCatalog.js` points at them directly. (The `IconTheme MacTahoe-blue` pragma in `shell.qml` refers to a *system* theme and is unrelated.) |
| `assets/os-logo.svg`, `os-logo-light.svg` | Referenced nowhere. |
| `components/settings/pages/ShadowPage.qml` | Orphan: the shadow page is implemented inline in `SettingsWindow.qml`. |
| 4 icon pairs: `control-centre/{back,connect,unlock,power-mode}` (dark + light) | Referenced nowhere. Five other unreferenced icons (brightness, volume, volume-muted, clear-all, input/trash) were **kept** as assets for features in the roadmap; the validator tracks them. |
| `settings.json` from the source tree | It was the author's personal runtime snapshot (mint-green theme, Fedora logo) and the app rewrites it. It is now git-ignored and preserved by `install.sh`. |
| `AUDIT.md`, `docs/REBUILD_PLAN.md`, `RELEASE.md`, `VALIDATION.md` | Point-in-time documents that were no longer true (they said the Settings window and persistent configuration did not exist). Replaced by the documents in this folder. |

## Removed obsolete code

All verified to have a single reference:

- `ConnectivityManager`: `connectedWifiName`, `wifiStatus`, `toggleWifi`, `bluetoothStatus`, `toggleBluetooth`,
  `connectedBluetoothCount`.
- `ControlCentreManager` pass-throughs: `canRunSystemAction`, `wifiStatus`, `toggleWifi`, `bluetoothStatus`,
  `toggleBluetooth`, `forgetBluetooth`, `activePowerMode`, `setPowerMode`, `mediaAvailable`.
- `SystemActionsManager.openSettingsEditor` + its `Process`, and `IslandSettings.settingsEditorUrl`.
- `Idle.activeScale`, `ControlCentrePopup.connectivityDialogOpen`, `SpotlightPopup.commandExitCode`.
- Motion tokens `contentScaleVariation`, `revealDistance`, `pressedScale`, `detailsCloseDuration`.
- `ColorManager.availableThemes`, `validTheme` (and five `console.log`s); `PaletteCatalog.isValidTheme`.
- Duplicate or unused imports (`components/theme`, `../theme`, `../popup`, `../animations`), and per-event
  debug logging (connectivity model changes, media init, notification count, weather "forecast updated").
  The one-shot startup connectivity audit logs were kept.
- A duplicated, unreachable branch and a body-less `if` in `IslandMorphController` (see defect 1), and seven
  copy-pasted handlers in `Island.qml`.

**Kept on purpose although nothing calls them yet:** `InputManager.deleteClipboardItem`,
`InputManager.switchToNextLayout`, `ConnectivityManager.forgetBluetooth` (working backends awaiting UI),
`shell.qml` `schemaVersion`, the `systemActionsConnections` holder, and `MotionReveal.contentData` (default alias).

## Defects found and fixed

1. **Island stops finishing its morph when animations are off** *(confirmed in the harness)*.
   With *Animations* off, *Reduced motion* on, or the `reduced-motion` preset, `motionEnabled` is false and
   `startSurfaceMorph()` took a "snap" path that set width and height but not radius. `surfaceMatchesTarget()`
   therefore never became true, `finishSurfaceMorph()` never completed, and the controller kept rescheduling
   itself. Observed in the original code in 9 of 12 scripted steps: `contentMode` stuck at `transition`, radius 15
   instead of 22/32/36, closed popups still marked *closing* with their viewports visible, wrong
   `activeModuleId`. After the fix: 0 of 12. (A second unreachable duplicate of the `!motionEnabled` branch and a
   body-less `if` were removed in the same function.)
2. **Settings upgrade lost user preferences.** `install.sh` replaced the whole directory, and `settings.json`
   lives in it. It now copies the existing file into the new tree (tested in a sandbox HOME), and no longer
   copies `.git`.
3. **`run-tests.sh` only syntax-checked one shell script.** `bash -n a b c` checks `a` and passes `b c` as
   arguments. It now loops over all scripts.

## Architecture changes

- **Popup lifecycle**: seven copies of `on<Popup>OpenChanged` collapsed into `popupOpenStateChanged(id, isOpen)`,
  `markPopupClosing`, `clearSettledPopupClosingStates`; `anyPopupOpen`/`anyPopupClosing` replace long `||` chains.
- **Popup geometry**: `activePopupSpec` and `popupReservations` replace four parallel if-chains for width,
  inset, height and radius, and two hand-written maxima for the reserved window size.
- **Morph controller**: one `snapSurfaceTo()` used for every no-animation case.
- **Logo catalogue** is data (`id`, `label`, file) with a validator and unit test; no dependency on a system theme.
- **Validator** gained six checks: logo catalogue ↔ files and self-contained logos, orphan components, duplicate
  imports, network I/O outside services, unreferenced icons, and a tree-size budget. Three unit-test files
  (`LayoutMath`, `PaletteCatalog`, `OsLogoCatalog`) and the harness were added.

### Deliberately not changed

- ~~Extracting a `PopupViewport` component~~: done in R48. Each popup keeps its own `visible` condition word for
  word; only the shared geometry, clip and close fade moved into the component, and the harness now samples every
  close in flight.
- **Moving weather fetching into a service**, **splitting `SettingsWindow.qml`/`IslandSettings.qml`**,
  **debouncing `writeAdapter()`** and **moving preferences to XDG**: each changes behaviour that cannot be
  verified without Quickshell; they are in the roadmap.
- **Renaming the `on<Colour>` properties** (qmllint `signal-handler-name-clash`, 8 occurrences): widespread
  rename, no observed failure.

## Verification

| Check | Original | Now |
|---|---|---|
| `scripts/run-tests.sh` | validator + 2 unit-test files passed (no harness; shell syntax checked for one script only) | passes: validator, 5 unit-test files, syntax of every shell script, 4 harness scenarios |
| qmllint: syntax errors | 0 | 0 |
| qmllint diagnostics (Quickshell-unknown noise included) | 1,007 | 985; no new kinds; `duplicate-import` 6→0, `unused-imports` 3→0, `unqualified` 853→841, `import` 107→106 |
| Harness, normal motion, 196 steps (single popups, all 42 ordered switches, rapid sequences at 40/120/260 ms, triples) | — | identical settled state to the original in 196/196 steps |
| Harness, auto-close (6) and size settings (9) | — | identical to the original |
| Harness, reduced motion (12) | 9 steps violate invariants | 0 violate |

## Limits

- Not run: real Quickshell, `FileView`/`JsonAdapter`, `Process` services, Wayland layer-shell, Hyprland, real
  hover and input masks, multiple monitors, performance. Behaviour of these is unchanged by design, but
  unverified.
- The harness compares settled states only; a transient visual difference during a morph would not be seen.
- A suspected "ghost viewport after rapid switching" was investigated and **not reproduced**; the old duplicated
  handlers were fragile rather than demonstrably wrong.
- `qmllint` here does not know Quickshell's types, so most of its remaining warnings are noise.
- `scripts/install.sh` was tested in a sandbox HOME with a fake `qs`, not on a real system.

## Findings left for follow-up

- `WeatherPopup.qml` (815 lines) does network I/O and parsing in the UI; its default location is a personal
  place name hard-coded in `IslandSettings.qml` (`weatherLocationName`).
- `IslandSettings.qml` (1,206 lines) mixes design tokens with shell scripts and system commands.
- `SettingsWindow.qml` (1,147 lines) holds every page inline.
- `PaletteCatalog.getThemeList()` repeats the theme ids by hand (a unit test now guards against drift).
- `signal-handler-name-clash` hazard on `on<Colour>` properties; `SettingsWindow.qml:374` sets `implicitHeight`
  on a `QtObject`.
- Cross-file exact duplication is small (0.8%): `ScreenRecordingDialog` ↔ `PowerActionDialog` (27 lines),
  `ClockDate` ↔ `ModuleButton` (16 lines).
