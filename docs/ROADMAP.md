# Roadmap

"Present" means the code exists in the source tree; it does not mean it has been run in a live Quickshell
session by this audit (see [TESTING.md](TESTING.md)).

## Feature status

| Feature | Where | Status |
|---|---|---|
| Idle island, clock, date, OS logo (43 selectable) | `components/idle/`, `assets/os-logos/` | Present |
| Pill modules, battery, keyboard layout, system tray | `components/pill/`, `components/tray/` | Present |
| Dashboard (system snapshot) | `SystemDashboardPopup`, `SystemInfoManager` | Present; best-effort data |
| Spotlight (apps, calculator, commands) | `SpotlightPopup`, `Calculator.js` | Present |
| Calendar | `CalendarPopup` | Present |
| Weather | `WeatherPopup` | Present; fetches in the UI, fixed default location |
| Power management | `PowerPopup`, `PowerManager` | Present; needs UPower |
| Control Centre: Wi-Fi, Bluetooth, media, toggles | `ControlCentrePopup`, services | Present |
| Screenshot / screen recording, DND, Caffeine, LocalSend | `QuickToggleManager` | Present; external tools required |
| Clipboard history, emoji picker, layout picker | `InputPopup`, `InputManager` | Present |
| Notification banner and centre | `NotificationManager` | Present; Mako only |
| Settings window (General, Appearance, Idle & Layout, Animation, Popups, Shadows, About) | `components/settings/` | Present |
| Persistent preferences (`settings.json`) | `shell.qml` | Present; no migrations, no export |
| Multi-monitor instances, hot-plug | — | Not implemented |
| Non-Hyprland compositors, X11 | — | Not implemented |

Implemented as service code but **not reachable from the UI yet**: deleting one clipboard item
(`InputManager.deleteClipboardItem`), cycling the keyboard layout (`switchToNextLayout`), forgetting a paired
Bluetooth device (`ConnectivityManager.forgetBluetooth`). Icon assets for brightness, volume and "clear all"
are also waiting for their features.

## Recommended additions

Ordered by value for the effort. Items marked *(service exists)* only need UI wiring.

### Finish what is half-built
1. **Wire the existing backends** *(service exists)*: per-item clipboard delete, click-to-cycle keyboard layout,
   "forget device" for Bluetooth.
2. **Brightness and volume sliders in the Control Centre** (icons are already in `assets/icons`), via
   `brightnessctl` and `wpctl`/`pactl` in a new `AudioBrightnessManager` service; add a mute toggle.
3. **Weather settings**: location search, units and refresh interval in Settings, with a neutral default
   instead of a personal location; move fetching and parsing into a `WeatherManager` service plus a pure
   `WeatherModel.js` with unit tests (then drop the validator exception).
4. **Notification actions and history**: expose notification action buttons, per-app mute, and grouped history;
   put a small adapter in front of Mako so `swaync`/`dunst` or Quickshell's own notification server can be used.

### Robustness
5. **Config store**: versioned schema with migrations, validation/clamping on load, atomic and debounced
   writes (currently every change calls `writeAdapter()` immediately), and a documented location under
   `$XDG_CONFIG_HOME` rather than inside the install directory.
6. **Import / export and profiles** (e.g. "work", "presentation"), plus *Reset to defaults* in Settings.
7. **Per-monitor Island** with screen identity, per-screen overrides and hot-plug cleanup; services stay shared.
8. **Capability detection in the UI**: grey out or hide toggles whose tool is missing (`grim`, `wf-recorder`,
   `makoctl`, ...) instead of failing silently; surface the result of `check-dependencies.sh` in *Settings > About*.
9. **Localized user directories** for screenshots and recordings (`xdg-user-dir` instead of the
   `XDG_PICTURES_DIR` environment variable, which is not normally exported).

### Usability
10. **Keyboard access**: global shortcuts / `IpcHandler` commands (`qs ipc call island toggle spotlight`) so
    popups can be opened from Hyprland binds; Escape and arrow-key navigation inside every popup.
11. **Do Not Disturb schedule and focus modes**; a timer for Caffeine.
12. **Calendar events** (read-only, e.g. via an ICS file or `khal`) and a world-clock row.
13. **Battery health, power-profile switching** (`powerprofilesctl`) in the Power popup.
14. **VPN / hotspot / airplane-mode toggles** in the Control Centre.
15. **Clipboard**: pin items, search, privacy mode (do not record).
16. **Accessibility**: a font-scale setting and a contrast-ratio check in the palette unit tests.

### Architecture and quality
17. **Popup registry**: describe each popup once (id, route, size, radius, component) and generate the open/closing
    flags, `activePopupSpec`, reservations and viewports from it; adding a popup then touches one file.
18. **Split `SettingsWindow.qml`** (1,100+ lines) into one component per page, and **split `IslandSettings.qml`**
    into tokens vs. system-command definitions.
19. **Rename the `on<Colour>` colour properties** (`onSurface`, `onPrimary`, ...) in `ColorManager` and
    `IslandSettings`: QML reads them as signal handlers (qmllint `signal-handler-name-clash`). They work today
    only because nothing assigns them from outside.
20. **CI**: run `scripts/run-tests.sh` (including the harness) and `qmllint` on every push; add a nightly job on a
    machine with real Quickshell and Hyprland for the checklist in `TESTING.md`.
21. **Test candidates**: `ConnectivityUtils.js` (needs the Networking enums stubbed), `EmojiData.js` shape,
    and an install/upgrade/uninstall test in a sandbox HOME.

## Release gate

Do not call the project production-ready until the real-shell checklist in [TESTING.md](TESTING.md) has been
run, multi-monitor behaviour is decided (supported or explicitly out of scope), config migrations exist, and
idle/expanded resource usage has been measured on the target hardware.
