# Roadmap

"Present" means the code exists in the source tree; it does not mean it has been run in a live Quickshell
session by this audit (see [TESTING.md](TESTING.md)).

## Feature status

| Feature | Where | Status |
|---|---|---|
| Idle island, clock, date, OS logo (45 selectable) | `components/idle/`, `assets/os-logos/` | Present |
| Pill modules, battery, keyboard layout, system tray | `components/pill/`, `components/tray/` | Present |
| Dashboard (system snapshot) | `SystemDashboardPopup`, `SystemInfoManager` | Present; best-effort data |
| Spotlight (apps, calculator, commands) | `SpotlightPopup`, `Calculator.js` | Present |
| Calendar | `CalendarPopup` | Present |
| Weather (location, country, units in Settings > Popups) | `WeatherPopup`, `WeatherManager` | Present |
| Power management | `PowerPopup`, `PowerManager` | Present; needs UPower |
| Control Centre: Wi-Fi, Bluetooth, media, volume and brightness sliders, toggles | `ControlCentrePopup`, services | Present |
| Screenshot / screen recording, DND, Caffeine, LocalSend | `QuickToggleManager` | Present; external tools required |
| Clipboard history, emoji picker, layout picker | `InputPopup`, `InputManager` | Present |
| Notification banner and centre | `NotificationManager` | Present; Mako only |
| Settings window (General, Appearance, Idle & Layout, Animation, Popups, Shadows, About) | `components/settings/` | Present |
| Persistent preferences (`~/.config/dynoshell/settings.json`): schema, migrations, validation, export/import, profiles | `shell.qml`, `ConfigManager` | Present; `FileView` I/O unverified live |
| Keybindings page (Hyprland Lua binds via `hyprctl eval`) | `KeybindingsManager` | Present; unverified live |
| Idle level HUD and persistent mini media player (circle artwork, waveform), pill media item, artwork palette | `IdleTransientManager`, `IdleMediaMini`, `MediaPill`, `MediaAccentExtractor` | Present; unverified live |
| Dashboard live metrics (CPU, temperature, network, swap, load) | `SystemMetricsManager` | Present |
| Multi-monitor instances, hot-plug | — | Not implemented |
| Non-Hyprland compositors, X11 | — | Not implemented |

Single clipboard item delete, Bluetooth *Forget*, right-click layout cycling and missing-tool detection
(*Settings > About*) are wired up (not yet exercised in a live Quickshell session). The "clear all" icon is still
waiting for its feature.

## Recommended additions

Ordered by value for the effort. Items marked *(service exists)* only need UI wiring.

### Finish what is half-built
1. ~~Wire the existing backends~~ — done (see Unreleased in the changelog).
2. ~~Brightness and volume sliders~~ — done (see the changelog).
3. ~~Weather settings and service~~ — done (see the changelog).
4. ~~Notification actions, per-app mute, grouped history~~ — done for Mako (see the changelog). **Still open:** an
   adapter in front of Mako so `swaync`/`dunst` or Quickshell's own notification server can be used; action buttons
   on the banner (only the history list has them).

### Robustness
5. ~~Config store~~ and 6. ~~import / export and profiles~~ — done (see the changelog).
7. **Per-monitor Island** with screen identity, per-screen overrides and hot-plug cleanup; services stay shared.
8. **Capability detection in the UI**: grey out or hide toggles whose tool is missing (`grim`, `wf-recorder`,
   `makoctl`, ...) instead of failing silently; surface the result of `check-dependencies.sh` in *Settings > About*.
9. **Localized user directories** for screenshots and recordings (`xdg-user-dir` instead of the
   `XDG_PICTURES_DIR` environment variable, which is not normally exported).

### Usability
10. ~~IPC commands for Hyprland binds~~ and ~~DND schedule / Caffeine timer~~ — done. Still open: Escape and arrow-key
    navigation inside every popup.
11. **Focus modes** (named bundles such as DND + Caffeine).
12. **Calendar events** (read-only, e.g. via an ICS file or `khal`) and a world-clock row.
13. **Battery health, power-profile switching** (`powerprofilesctl`) in the Power popup.
14. **VPN / hotspot / airplane-mode toggles** in the Control Centre. Needs a `nmcli`/`rfkill` service, new icons
    and a wider toggle row (it holds five buttons today).
15. **Clipboard**: pin items, search, privacy mode (do not record).
16. **Accessibility**: a font-scale setting and a contrast-ratio check in the palette unit tests.

### Architecture and quality
17. **Popup registry**: describe each popup once (id, route, size, radius, component) and generate the open/closing
    flags, `activePopupSpec`, reservations and viewports from it; adding a popup then touches one file.
18. **Split `SettingsWindow.qml`** (1,100+ lines) into one component per page, and **split `IslandSettings.qml`**
    into tokens vs. system-command definitions.
19. **Rename the `on<Colour>` colour properties** (`textOnSurface`, `textOnPrimary`, ...) in `ColorManager` and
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
