# Feature inventory and rebuild status

Statuses describe source presence, not verified runtime completion.

| Feature | Current source | Status / next work |
|---|---|---|
| Idle Island | `components/idle/` | Implemented in source; runtime regression tests required |
| Pill Module | `components/pill/` | Implemented in source; runtime regression tests required |
| Clock / date | `components/idle/`, `components/pill/` | Implemented in source |
| Battery | `PowerManager.qml`, UI components | Present; backend availability depends on UPower |
| Keyboard layout | `InputManager.qml`, `KeyboardIndicator.qml` | Present; verify supported layouts |
| Dashboard | `SystemDashboardPopup.qml`, `SystemInfoManager.qml` | Present; system data is best-effort and runtime must be tested |
| Spotlight | `SpotlightPopup.qml`, `Calculator.js` | Present; application index depends on Quickshell DesktopEntries |
| Calendar | `CalendarPopup.qml` | Present |
| Weather | `WeatherPopup.qml` | Present; provider/network availability is external |
| Power Management | `PowerPopup.qml`, `PowerManager.qml` | Present; actions depend on UPower/platform support |
| Control Centre | `ControlCentrePopup.qml` and subcomponents | Present; requires runtime regression tests |
| Wi-Fi / Bluetooth | `ConnectivityManager.qml` | Present; depends on NetworkManager/BlueZ capabilities |
| Media | `MediaManager.qml` | Present; depends on MPRIS players |
| Quick Toggles | `QuickToggleManager.qml` | Present; individual actions have external dependency requirements |
| Screenshot / recording | service and popup components | Present in source; runtime tools and permissions must be verified |
| DND | notification integrations | Present in source; daemon-specific behavior |
| LocalSend | Quick Toggle integration | Optional external application; not bundled |
| Caffeine | Quick Toggle integration | Depends on supported inhibition backend |
| Clipboard | Input popup/service | Present in source; verify clipboard provider |
| Emoji picker | Input popup + `EmojiData.js` | Present in source |
| System Tray | `SystemTrayPill.qml` | Present; depends on StatusNotifier integration |
| Notification Centre | `NotificationManager.qml`, `NotificationCentrePopup.qml` | Present; currently Mako-oriented |
| Notification banner | `NotificationBanner.qml` | Present; verify auto-hide and overlay input behavior |
| Graphical Settings | Not present | Not implemented |
| Persistent JSON configuration | Not present | Not implemented |
| Configuration migrations/profiles | Not present | Not implemented |
| Multi-monitor independent instances | Not present | Not implemented |
| Platform adapter framework | Partial service integrations | Not implemented as a general adapter layer |
| X11 compatibility | Not validated | Unsupported / unverified |

## Migration phases

### Phase 1 — stabilization (current milestone)
- Correct verified geometry and Calculator defects.
- Bound the notification-monitor recovery loop.
- Move Spotlight command execution and Settings file launch into shared services.
- Add reproducible static and unit tests.
- Improve source documentation and safe installation scripts.
- Avoid broad controller rewrites.

### Phase 2 — runtime regression foundation
- Add a manual runtime test matrix for every popup lifecycle.
- Verify no input-mask leaks after close.
- Measure startup, idle CPU/RAM, and morph frame timing on target hardware.
- Add QML linting in an environment with the matching Qt/Quickshell modules.

### Phase 3 — configuration and Settings application
- Define versioned schema and defaults.
- Implement atomic persistence and migration.
- Build independent Settings window and page model.
- Wire controls to live settings with validation and rollback.

### Phase 4 — screen and platform architecture
- Define stable screen identity and per-screen overrides.
- Instantiate per-screen visual state while sharing global services.
- Handle hot-plug/reorder and disconnected-screen cleanup.
- Extract capability adapters and fallback behavior.

### Phase 5 — release hardening
- Runtime test on each claimed compositor/distribution.
- Verify installation, upgrade backup, rollback and uninstall.
- Publish only measured resource numbers and tested compatibility.

## Release gate

This milestone is **not a production release**. Do not mark the project production-ready until the Settings app, persistent config, multi-monitor support, runtime tests, performance measurements, and install/upgrade tests are complete.
