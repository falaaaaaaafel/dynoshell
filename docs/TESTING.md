# Testing

```sh
scripts/run-tests.sh          # everything below that can run without Quickshell
```

## Layers

| Layer | Command | What it proves | What it does not prove |
|---|---|---|---|
| Static validator | `python3 -I scripts/validate-static.py` | Relative imports resolve; no duplicate QML ids, imports or `IslandSettings` members; every `settings.x` reference exists; SVGs parse and have dark+light variants; dynamic icon names resolve; OS-logo catalogue and files agree and logos are self-contained; no orphan components; no process or network I/O in visual components (WeatherPopup is a tracked exception); bounded command output; single service instances; tree-size budget | That QML parses or binds correctly |
| Unit tests | `node tests/unit/<name>.test.cjs` | `Calculator`, `ColorMath`, `LayoutMath`, `PaletteCatalog`, `OsLogoCatalog`, `ConfigStore`, `Keybindings`, `SettingsCatalog`, `ClockFormat`, `InputSettings` (the keyboard, mouse and touchpad options: ranges, Lua text, `kb_options` groups, reading `hyprctl -j getoption`), `ConnectivityModel` (signal, security, password rules, Wi-Fi and Bluetooth grouping, status text), `SpotlightSelection`, `SpotlightSelection`, `SystemMetrics`, `IdleTransient`, `NotificationModel`, `ColorExtract`, `AccentDerive` (media accent family, contrast pairs), `ClipboardRecording`, `ToggleRequirements` and `MakoConfig` (run their shell snippets against fake `wl-paste`, `cliphist`, `makoctl`), `SystemLevels`, `DashboardModel`, `DndSchedule`, `EmojiData`, `IpcRoutes`, `WeatherModel` behaviour | Anything that needs the QML engine |
| Shell syntax | `bash -n scripts/*.sh` | Scripts parse | Script behaviour (covered by the installer test below) |
| Weather service | `python3 -I tests/harness/weather_service_test.py --python <python-with-PySide6>` | The real `WeatherManager` against a local fake Open-Meteo server: success, caching, not found, HTTP error, invalid JSON, incomplete data, empty location, settings change, stale-response handling | Real network behaviour, real API schema changes |
| Installer | `tests/install-test.sh` | `install.sh` and `uninstall.sh` in a temporary `HOME` with fake `qs`/`makoctl`: fresh install, dry run, missing Quickshell, upgrade with backup, legacy settings carry-over, Mako config edit (backup, no duplicates, reload), `autostart.lua`, opt-in `hyprland.lua` edit, `XDG_CONFIG_HOME`, uninstall and its leftovers message | Real Hyprland/Mako, a real terminal (checked by hand through a pseudo-terminal only) |
| Media accent | `python3 -I tests/harness/media_accent_test.py --python <python-with-PySide6>` | The real `MediaAccentExtractor` (Canvas pixel read) on generated cover images: warm and cool covers give readable accents, a grey cover gives none, a light surface darkens the accent, inactive / missing / empty sources clear it | Real artwork from a player (remote URLs, odd formats) |
| Popup input grab | `python3 -I tests/harness/popup_grab_test.py --python <python-with-PySide6>` | The real `PopupInputGrab` against a stand-in for `HyprlandFocusGrab`: the grab starts and stays while a popup is open, a clear from the compositor is reported once and only while a popup is open, a late clear after closing is not a dismissal, the grab can start again | What Hyprland does with the protocol; real clicks and focus (read from the Hyprland source, never run) |
| Keybindings service | `python3 -I tests/harness/keybindings_service_test.py --python <python-with-PySide6>` | The real `KeybindingsManager` against a fake Hyprland (`hl.bind` / `hl.unbind`, the documented reply "ok" or the Lua error) and a fake `FileView`: every shortcut is bound exactly once (also when the shell learns its shortcuts after `keybinds.lua` was loaded, after a reload, and when two actions swap keys); a failing call stops the queue, is reported, and the next change re-applies everything, including removals made while it was broken; a call that never answers is given up on after a timeout and does not block later changes; Use suggested keeps custom shortcuts | What a real `hyprctl eval` prints; real Hyprland key handling |
| Keybindings page | `python3 -I tests/harness/keybindings_page_test.py --python <python-with-PySide6>` | The real Settings > Keyboard page with real clicks and key presses: fields always show the stored shortcut (typing, capture, Clear, Clear all, Use suggested), a captured combination ends the capture, refused shortcuts (clash, Shift only, invalid text) revert and say why, Escape cancels, a capital letter or "+" is typed rather than captured, Try again appears after a failure | That a real compositor delivers keys it has not bound itself |
| Connectivity service | `python3 -I tests/harness/connectivity_service_test.py --python <python-with-PySide6>` | The real `ConnectivityManager` against stand-in Networking and Bluetooth modules: devices are found, every state, security type, failure reason and internet state maps to its plain word, a password is sent only when there is one, a connected network cannot be forgotten, an adapter without auto-connect is handled, Airplane mode works both ways and respects a hardware switch | What NetworkManager and BlueZ report on a real machine |
| Input options service | `python3 -I tests/harness/input_options_service_test.py --python <python-with-PySide6>` | The real `InputOptionsManager` against a fake Hyprland (`eval`, `reload`, `getoption`) and a fake `FileView`: nothing is sent before it is ready, stored options are applied once, a burst or a slow drag is one eval, Hyprland's own `kb_options` are kept, removing an option reloads and reads again (also when an older read is still running), a refusing, silent or reading-hung Hyprland is reported and does not block the next change, a reload applies the options again, a reset made from outside (Reset to defaults) reloads, junk in the stored text is cleaned | What a real Hyprland does with the Lua (names read from its source, never run) |
| Input layouts service | `python3 -I tests/harness/input_layouts_service_test.py --python <python-with-PySide6>` | The real `InputManager` layout functions: add, remove (never the last one), move; unknown or unsafe codes refused; one change at a time; a failed write is reported and unlocks the page | What a real `hyprctl eval` does with the layouts |
| Power service | `python3 -I tests/harness/power_service_test.py --python <python-with-PySide6>` | The real `PowerManager` against a stand-in UPower: every device state maps to the right `chargeMode` (charging, plugged, nothing), a missing or not-ready battery shows nothing, and the mode follows changes | What real UPower reports for a given laptop or charger |
| Settings window | `python3 -I tests/harness/settings_window_test.py --python <python-with-PySide6>` | The real `SettingsWindow` with stand-in services: every page of the catalogue loads the right file with no Qt warning; old page ids open their new page; search ranks and opens results and scrolls the page to the setting; the Wi-Fi page joins, leaves and forgets networks (password box, validation, wrong password, no reshuffle while typing, scan start and stop), the Bluetooth page pairs, connects and forgets devices, the Network page shows the internet state, Airplane mode and the cable, the Keyboard page lists, and its sliders, choices and Reset change only their own options, the Mouse & Touchpad page shows Hyprland's value and stores a change, the Power page sets the power mode, the System Info page reads its snapshot, muted-app switches toggle the right app, the Sound & Display page drives the levels service (volume, mute, brightness, floor of 5 %, hidden when unavailable, no service); every searchable entry exists on its page | How a page looks (see the rendered screenshots), that a control writes the right preference, live volume or brightness |
| Notification list | `python3 -I tests/harness/notification_list_test.py --python <python-with-PySide6>` | The real `NotificationCentrePopup` with 1, 3 and 12 notifications: no row cut off while the list fits, the edge mask exists only while the list scrolls, fade is 0 / full at the start / middle / end of the list, and the panel has the palette's surface colour | How the mask looks on a real compositor (checked with rendered screenshots only) |
| Levels service | `python3 -I tests/harness/levels_service_test.py --python <python-with-PySide6>` | The real `SystemLevelsManager` against the fake system: one slider value reaching the panel and every DDC/CI monitor (scaled per monitor), drag coalescing for brightness and volume, minimum brightness, desktop (monitors only) and laptop (no ddcutil) cases; volume follows `pactl subscribe` events (stream events ignored, bursts read once, restart after death, backoff and fallback to a slow poll when pactl is missing), no brightness polling without a backlight, nothing runs after monitoring stops | Real `ddcutil`/`brightnessctl`/`wpctl` behaviour |
| Toggles service | `python3 -I tests/harness/toggles_service_test.py --python <python-with-PySide6>` | The real `QuickToggleManager` against a fake `Quickshell.Io` (stubs/Quickshell/Io) and a fake Mako: DND schedule (window opens/closes, user-enabled DND left alone, invalid times, disabling) and Caffeine auto-stop | Real `makoctl`/`systemd-inhibit` behaviour |
| Config service | `python3 -I tests/harness/config_service_test.py --python <python-with-PySide6>` | The real `ConfigManager`: load normalisation, reset, export/import, profiles | `FileView` reads/writes, atomic rename |
| Harness | `python3 -I tests/harness/run.py --python <python-with-PySide6>` | The real `Island`, `IslandSettings` and popup layers settle correctly for 8 scripted scenarios (196-step popup matrix, reduced motion, auto-close, size settings, idle HUD / mini media geometry, idle hover with centring and radius checks, media accent follow and return, charging bolt / plugged-in dot / clock separator: shown right of the clock, surface widened by exactly its width, blink off with reduced motion or low-resource mode, odd separators fall back to the dot) | See below |
| qmllint | `qmllint` (Qt 6) | Syntax and many type errors | Quickshell types are unknown to a stock Qt install, so expect hundreds of `unqualified`/`import` warnings; compare against a baseline rather than expecting zero |

### The harness

`tests/harness/run.py` loads the real QML under Qt Quick (offscreen, software rendering). Quickshell modules
are replaced by minimal stubs in `tests/harness/stubs/`, and the eleven services are replaced by mocks
generated from the declarations of the real service files (`gen_mocks.py`), so UI bindings see the same
property surface. Every 40 ms while a step runs it also samples the surface and the module viewport, and drives the real pointer
(`hover:on` / `hover:off` use `QTest.mouseMove`, so the real `HoverHandler` reacts). After every scripted step it waits
for the island to settle and checks:

- rendered surface width/height/radius equal the target (±0.5 px);
- `contentMode` is not stuck at `transition`;
- no popup remains in the `closing` state;
- at most one popup viewport is visible, and none while the module is closed;
- while the module opens, the viewport stays inside the surface and its opacity never runs ahead of the morph
  (`reveal_problems`);
- idle with media is wider than idle without it by exactly the decoration (`media_width_problems`);
- the resting idle surface is a pill; the hovered one is a box whose radius equals `hoverSurfaceRadius`
  (`hover_radius_problems`);
- no unexpected Qt warnings.

Install PySide6 into a virtual environment (`python3 -m venv venv && venv/bin/pip install PySide6`; it also
needs `libegl1 libgl1 libxkbcommon0 libfontconfig1 libdbus-1-3`) and pass `--python venv/bin/python` or set
`QTPY`. Without PySide6 the harness reports `SKIPPED`.

**Limits.** The harness does not exercise `FileView`/`JsonAdapter`, `Process`, layer-shell windows, Hyprland,
the compositor-level pointer (the harness moves a Qt pointer only), input masks, multiple monitors, or performance (popups run against mocked services; the Qt test runner
routes every non-loopback network request to a closed local port so tests stay offline); only settled states are compared, not
transient frames; and mocked services hide real service behaviour. It is a regression net for the island's
state machine, not a substitute for running the shell.

## What still needs the real shell (Hyprland + Quickshell, on the target machine)

1. `qs --path "$PWD" --no-duplicate` starts without errors in the log.
2. Open and switch between every popup, with the pointer inside and outside the island; confirm the
   input region follows the popup and does not leak after closing.
3. Toggle Animations off and Reduced motion in Settings and repeat (2) (the regression the harness covers
   only in mocked form).
4. Change a setting, restart, confirm it persisted; delete `settings.json` and confirm a clean first start.
5. `qs ipc call island toggle spotlight` (and the other popup names) from a terminal and from a Hyprland bind;
   DND schedule across a real window boundary; Caffeine auto-stop.
6. Notification banner and centre with Mako; DND; screenshot and recording; clipboard history.
7. Run `scripts/install.sh` twice and confirm `settings.json` survives and a backup exists.
8. Measure idle CPU/RAM and morph frame time before publishing any number.
