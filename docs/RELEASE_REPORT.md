# Release report: DynoShell 0.4.0

Decision: **stable once the owner's live check passes.** Everything that can run without a real Hyprland session
passes (see Gates). The release is tagged and published only after the owner runs the
[short live check](#short-live-check-for-040-about-10-minutes) below on their own computer and it passes. Until then
there is no `v0.4.0` tag.

**Which commit becomes 0.4.0:** `0f742fe` (R39 Wi-Fi fix), not the newest commit on `main`. The features made after it
(Bluetooth details, privacy dots, workspaces, tray menu, dashboard, Settings redesign; see *Unreleased* in
`CHANGELOG.md`) are new and only tested with stand-ins, so they wait for the next release. The publish commands at the
end tag that commit and build the archive from it.

The previous release, 0.3.0-beta.1, was published by the owner on 2026-12-18.

## Test levels

* **tested live**: run on a real Hyprland + Quickshell session. *Nothing has this level yet.*
* **tested with mocks**: run against the real QML or script with a stub (offscreen Qt Quick with Quickshell stubs, fake
  `hyprctl`/`makoctl`/`pactl`/`brightnessctl`/`wl-paste`/`cliphist`, temporary `HOME`).
* **not tested**: written but never executed.

## Gates

| Gate | Result |
|---|---|
| `scripts/run-tests.sh` | Locally 80 passed, 0 failed, 1 skipped (shellcheck not installed here) after the R47 changes (R46: 80, R45: 80, R44: 80, R43: 76, R42: 72, R41: 64, R40: 64, R39: 62) (the first R44 run found a new property named `onBattery`, which QML reads as an event handler and which broke the generated test stand-ins; renamed `runningOnBattery`). **On GitHub Actions (Ubuntu 24.04, `--strict`) the last confirmed run was after R14: all green with none skipped**; the run for R19 has not happened yet (nothing is pushed). |
| Static validator | passes |
| `shellcheck` | **passes in CI** (0.9.0) after R22; not run locally |
| `qmllint` | CI runs it as an informational step; it printed nothing and I could not tell whether it really linted, so treat it as **not verified** |
| Install, upgrade, uninstall in a temporary `HOME` | 50 checks pass (`tests/install-test.sh`) |
| Archive extracted into an empty directory, tests run | `dynoshell-0.4.0.tar.xz`: 56 passed, 0 failed, 1 skipped (shellcheck); the same run includes the installer test |
| Live Hyprland checklist | **not run** |

## Findings

| ID | Finding | Status | Commit | Evidence | Test level |
|---|---|---|---|---|---|
| B1 | Keybinds must use the Lua API (`hyprctl eval`) | Fixed | `a4bf6af` | `Keybindings.js` Lua-only, 117 unit cases; manager checks stdout `ok`, re-applies on reload | mock (fake `hyprctl`); Lua API names come from web documentation, **not verified live** |
| B2 | IPC must select the instance | Fixed | `a4bf6af` | `qs -c dynoshell` / `qs -p dir` in `IpcRoutes`, README; unit tested | mock |
| B3 | DND vs DynoShell's own banner | Fixed | `0a0c819`, `84e1003` | `bannerCandidates` honours DND, critical passes; service test (manual and scheduled DND) | mock |
| B4 | PlainText and sanitising | Fixed | `bbe734f`, `06743b4` | every `Text` is `PlainText`, validator check enforces it; markup/entities unit tests | mock |
| B5 | App name `constructor` | Fixed | `f1106f4` | `Object.create(null)` maps; unit cases for `constructor`, `__proto__`, `toString` | mock |
| B6 | Unsafe migration | Fixed | `f1106f4` | versions, backup before migrating, never overwrite newer/unreadable file (`saveBlocked`); config harness 13 steps | mock (`FileView` itself is a stub) |
| B7 | Keyboard layout file | Fixed | `a4bf6af` | written atomically to `<config>/input.lua`, applied via `hyprctl eval`; shell snippet run with fake `hyprctl` (rc 0 on ok, 1 on error) | mock |
| B8 | run-tests skips silently | Fixed | `f5c44d3` | summary line, `--strict` fails on skips | live (script run here) |
| B9 | LICENSE, VERSION, package, CI, .gitignore | Fixed | `93c1a4f` | GPL-3.0-or-later `LICENSE`, `NOTICE`, `VERSION` 0.3.0-beta.1, `scripts/package.sh` (two builds are byte-identical), `.github/workflows/ci.yml`; the workflow was **never executed** | package script: live here; CI: not tested |
| P1 | Polling | Fixed (partly) | `1127234` | volume follows `pactl subscribe` with backoff and fallback; brightness is **still polled** every 4 s, only when a backlight answers. CPU use was **not measured** | mock |
| P2 | `brightnessctl --class=backlight` | Fixed | `1127234` | query and set commands; parser accepts only class `backlight`; 49 unit cases | mock |
| P3 | Clipboard switch | Fixed | `6a177f6` | setting, password-manager hint skipped, external watcher detected; 20 unit cases with fake tools; README privacy section | mock |
| P4 | Notification history claim | Fixed by rewording | `84e1003` | the centre shows `makoctl list`; `makoctl history` is not merged, so the docs no longer claim it | docs |
| P5 | Stale Mako mode, hot reload | Fixed | `84e1003` | mode re-asserted by a timer; config check and "Add to Mako config" button; 32 unit cases (symlinks, odd paths); service test 16 steps | mock |
| P6 | `uname -n`, cliphist fallback, dependency lists, minimum versions | Fixed | `6fa8788` | validator check 15b compares the lists; COMPATIBILITY minimum versions table | mock; the minimum versions come from documentation, not from testing old releases |
| P7 | Disable toggles for missing tools | Fixed | `5f59326` | `ToggleRequirements.js`, 23 unit cases; button dims and is inert, **no visible tooltip** (About lists the missing programs) | mock |
| P8 | Installer sandbox tests | Fixed | `c55c596` | 50 checks in a temporary `HOME` with fake `qs`/`makoctl`; also driven through a pseudo-terminal for colour/UTF-8 | mock; never run on a real system |
| P9 | Escape closes popups; font audit | Partly | `fb2ca90` | `Shortcut` for Escape and focus mode `OnDemand` added; the Keybindings key field handles Escape itself; `KeyboardPage` message font 9 to 10 px. **Other 8-9 px labels remain** | Escape: **not tested** with real key focus |
| P10 | English comments, audit logs, export/import | Fixed | `fb2ca90` | comments translated; `[Connectivity Audit]` removed; export holds settings only (test fails without the fix) | mock |

### Findings that were wrong, deferred or only partly done

* **P4:** resolved by changing the claim, not the code. Merging `makoctl history` would show dismissed items as if
  they were pending.
* **P1:** the finding asked for less polling. Volume is now event driven; brightness has no event source in these
  tools and stays on a slow poll. No CPU figure was measured.
* **P9:** only one font was raised; the rest of the 8-9 px labels need a design decision.
* **Group F:** the colour property rename is done (`on<Colour>` to `textOn<Colour>`, `228017b`). The **popup registry and
  the split of `SettingsWindow.qml` (about 1500 lines) are not done.** The release prompt classes them as post-release
  work.
* **Group G (multi-monitor):** **not implemented.** The README and the changelog state the single-monitor limit.

## Requests from the owner outside the finding list

| Request | Status | Test level |
|---|---|---|
| Apple and Windows OS logos | Done (`77ca525`); drawn for this project, NOTICE records it | rendered and viewed; unit test counts 45 logos |
| Terminal installer with graphics | Done (`c55c596`) | pseudo-terminal and sandbox `HOME` |
| Icons in dark and light mode | Plain `Image` icons moved to `AdaptiveIcon` (`65fe1a0`, `b9c8f41`); the validator already checks that dark and light variants have the same shapes | rendered in both modes (dashboard, weather); other popups **not tested** visually |
| Banner still doubled | Cause on your machine is most likely the missing `[mode=dynoshell]` section in the Mako config. The shell now detects that and offers a one-click fix; the installer can add it. **Not reproduced**, so not confirmed | mock |
| Notification popup without backdrop | Done (`94fc59c`) | rendered |
| Keybinding feature in Settings | Reimplemented for the Lua API (B1/B2) | mock; **not tested live** |
| Mini media: circle artwork left, waveform right, shown while paused, in the pill, palette colours | Done (`a469d70`), redesigned in R2/R3 below | 12-step canvas test with generated covers and rendered in dark and light; **real player artwork (remote URLs) not tested** |

## Follow-up requests (R and U findings)

| ID | Request | Type | Status | Commit | Evidence | Test level |
|---|---|---|---|---|---|---|
| R1 | Hovered idle: edges too tight, gap between clock/logo and date too wide | Issue | Fixed | `f50eddb` | Cause: `expandedHeight` was computed from the 30 px pill height, but the header is shorter when expanded, so 6 px fell between clock and date. Now computed from the header height (22 px); edge inset default 8; migration 2 to 3 raises a stored 4. Unit tests (migration, 44 cases); rendered before and after (edges about 14 px, gap about 10 px) | mock + render |
| R2 | Mini media on the idle surface: round cover (no border, padding in Settings) left, idle content, waveform right, width follows content; hover shows the same layout scaled | Update | Done | `88b77d0` | The cover and waveform live inside the scaled idle content; `LayoutMath.mediaDecor` (unit tested); harness check that the idle surface with media is wider by exactly the decoration (fails when mutated); rendered compact, hovered, paused, dark and light | mock + render |
| R3 | Pill module: cover leftmost, waveform rightmost | Update | Done, **one interpretation** (see below) | `88b77d0` | Same decoration on the module ends; rendered | render |
| R4 | Dashboard height adapts to its content | Issue | Done | `adf72d8` | Gauge row sized from the popup width, total height from `LayoutMath.dashboardLayout` (unit tested); `dashboardPopupHeight` preference removed; reserved-size and popup-matrix scenarios pass; rendered | mock + render |
| R5 | Pill module content appeared before the island finished morphing | Issue | Fixed | `4426365` | Cause: the module viewport was as wide as the content and clipped to itself, not to the growing surface; the fade started at progress 0. Now clipped to the surface, fade window 0.35 to 1.0 of the morph progress (`revealWindow`, unit tested). Harness samples every 40 ms: viewport inside surface, opacity never ahead of the morph; both checks fail when the old code is restored (two mutations). Spring measured: first reaches target at about 110 ms, so the content is complete then, not late | mock |
| R6 | Spotlight: choose an application with the arrow keys, active only after the first arrow press | Update | Done | `2ac7520` | `SpotlightSelection.js` (21 unit cases). The QML wiring (key handlers, highlight, scroll) loads in the popup matrix but the key presses themselves were **not** driven | mock (logic); **UI keys not tested** |
| R7 | Hovered idle: a box with a relevant corner radius | Update | Done | `721c4f5` | Radius = nearest content radius + its edge distance (concentric), capped at half the short side: 12.24 px with media, 22.8 px without, at defaults. 10 unit cases incl. corner clearance; harness `idle-hover` moves a real Qt pointer and compares the rendered radius with the formula (fails when the branch is disabled); rendered dark and light | mock + render |
| R8 | Idle media: cover becomes a rounded square while hovered | Update | Done | `f94778f` | `CoverArtwork` (renamed from `CircleArtwork`) takes a corner ratio, 0.5 at rest to 0.30 hovered, following the surface progress; rendered dark and light. The animation in motion was **not** viewed (only the end states) | render |
| U1 | While a popup is open DynoShell owns pointer and keyboard; a click outside closes the popups and returns input to the active application | Update | Done in code, **not live-tested** | `bd8c209` | `PopupInputGrab` uses Quickshell's `HyprlandFocusGrab` (documented in the Quickshell source). Hyprland source (`FocusGrab.cpp`, `InputManager.cpp`, read, not run): a press outside the whitelisted surfaces ends the grab and the application never receives that press. Service test with a stand-in grab (9 steps, one mutation shown to fail) | mock; **not tested live** |
| R9 | Hovered idle: the date must be centred on the surface | Issue | Fixed | `3cdb7cc` | Cause: the text block was centred between the cover and the waveform, so it moved when only one end had content. Both sides now reserve the wider end (`IdleContent.sideAt`). Harness `idle-hover` measures clock and date centres against the surface centre with a real pointer (fails on the old layout); rendered dark and light, centred within 0.5 px | mock + render |
| R10 | Notification popup: messy edge fade | Issue | Fixed | `3ca7657` | Four causes, all measured: the fade overlay sat inside the layout `Column` (laid out below the list, y 362 instead of 74); strips of surface colour cannot match a translucent tinted panel (now an alpha mask, `ScrollEdgeMask`); the panel height ignored the 30 px group headers so the last row was cut even for 3 notifications; the banner shadow did not fade with the banner. New harness test `notification_list_test.py` (8 steps, two mutations fail); validator check 16b. The banner shadow fix is **only validated statically** (no harness for the banner) | mock + render |
| R11 | Hovered idle: cover art height equals clock + date height | Update | Done | `3cdb7cc` | `hoverContentBlockHeight` = header + date (34 px, 40.8 scaled), `LayoutMath.mediaCover` interpolates from the resting circle; 71 unit cases; harness reads the rendered cover size | mock + render |
| R12 | Accent follows the playing artwork, returns when media stops | Update | Done | `c5ed3b7` | `AccentDerive.js` (24 unit cases, every text-on-accent pair at contrast >= 4.5), applied in `PopupPalette`, so every popup and Settings follow. Harness `accent` scenario: start, follow, return, and a mutation fails. The pill and dashboard keep their older tint path | mock + render |
| R13 | Spotlight: choose with the arrow keys | Update | Already done (R6) | `2ac7520` | The uploaded archive (`...beta.11`) is older than R6. The UI key presses are still **not driven** by a test | mock (logic); **UI keys not tested** |
| R15-R18 | OS logos: monochrome without a card, a much larger catalogue, original Apple, Windows 11 | Update | Done | `2d4e10a` | 76 single-colour logos (Simple Icons CC0, Font Logos Unlicense; Windows 11 from Simple Icons 9.21.0, the last release that has it). Tinted at runtime (`AdaptiveIcon`). Old ids resolve through aliases. Not available as free monochrome marks, so left out: Chakra, KaOS, Linux Lite, SteamOS; HarmonyOS, NetBSD and Unraid were dropped because only wordmarks exist. A unit test checks every file (one black fill, square viewBox, no card) | mock + render |
| R20 | Notification centre and banner panels black in every theme; bell glyph invisible in light mode | Issue | Fixed | see `git log` | Found while preparing screenshots. Cause: `Qt.rgba(base.r, ...)` on a hex string (channels are undefined = 0). Fixed with a typed `color` property; `notification_list_test` now compares the panel colour with the palette (fails on the old code); validator check 16c rejects the pattern anywhere. The banner has no harness: fix checked statically and by render | mock + render |
| R21 | The CI workflow could not start (GitHub ran no job) | Issue | Fixed | `git log` (R21) | Found on the first push to GitHub: an unquoted step name with `: ` is invalid YAML. Names quoted; validator check 16d rejects the pattern in workflow files. Confirmed by a real CI run | tested on GitHub's runner |
| R22 | First real shellcheck run reported three findings | Issue | Fixed | `git log` (R22) | SC2034 unused variable, SC2164 unchecked `cd`, SC1003 spinner quoting. Behaviour unchanged; installer test passes; CI shellcheck now green | tested on GitHub's runner |
| R14 | Keybindings are unstable | Issue | Fixed in code, **not live-tested** | see `git log` (R14) | Causes found and each covered by a test that fails without the fix: the field lost its binding after a capture (Clear / Clear all / Use suggested left stale text); a shortcut learned after `keybinds.lua` was loaded was bound twice; a failed or hung `hyprctl` left the manager believing the change was applied and blocked later changes; Use suggested deleted custom shortcuts; typing `+` or Shift+digit could not be entered or captured. New: `keybindings_service_test` (17 steps, 5 mutations fail), `keybindings_page_test` (18 steps, real clicks and keys, 2 mutations fail), 146 unit cases. Success is still decided from `hyprctl eval` printing exactly `ok` (the Hyprland docs say it returns "ok" or the error); not run against a real Hyprland | mock; **not tested live** |
| R19 | Settings: full overhaul (GNOME Settings / macOS System Settings as references) | Update | Done in code, **not live-tested** | see `git log` (R19) | 13 pages in three groups with search (name, keywords, page; result opens the page and scrolls to the item); new Sound & Display page; one file per page; `SettingsCatalog.js` with 334 unit cases (every `title:` in a page is searchable, every entry exists on its page, old ids map). `settings_window_test.py` loads the real window and checks 13 pages, 73 behaviours (search, scroll, legacy ids, levels wiring) and fails on 5 mutations. Also fixed: accent swatches buried under the logo grid, double window shadow, slider binding loop. No preference was added, removed or renamed | mock + render |
| R23 | Idle: charging bolt (green, glow, very slow blink), plugged-in dot (white, glow, slow blink) right of the clock; clock written `12.15` | Update | Done in code, **not live-tested** | see `git log` (R23) | `PowerManager.chargeMode` (13-step service test); `PowerIndicator` in the centred header group; harness scenario `idle-power` (23 steps: right of the clock, surface widened by exactly its width, with media and hover, blink off with reduced motion / low-resource); `ClockFormat.js` (24 unit cases) and the new `clockSeparator` preference (default `.`, older files stay valid, 8 more config cases). Six deliberate breakages are caught. Looks checked only in renders; the real battery states come from UPower and were **not** seen live | mock + render |
| R24 | Settings: Power page, System Info page, muted-apps list in Notifications | Update | Done in code, **not live-tested** | see `git log` (R24) | `PowerPage` (battery rows, power mode choice, no-battery note, Performance only when offered, unknown mode explained), `SystemPage` (snapshot on open, Refresh, joined session and processor text), `SettingsInfoRow`, `NotificationModel.knownApps` (9 unit cases) and the muted-apps switches. `settings_window_test.py` now checks 15 pages and 88 behaviours; six deliberate breakages are caught. The real values come from UPower, power-profiles-daemon and the shell snapshot and were **not** seen live | mock + render |
| R25 | Settings: Connections group with Wi-Fi, Bluetooth and Network pages | Update | Done in code, **not live-tested** | see `git log` (R25) | `ConnectivityModel.js` (121 unit cases), `ConnectivityManager` plain-word helpers (20-step service test against stand-in Networking and Bluetooth), `WifiPage`, `BluetoothPage`, `NetworkPage`, `SettingsListRow`, `SettingsPasswordInput`, `SignalBars`. The window test now covers 18 pages and 148 behaviours (join with a password, wrong password, forget with confirmation, enterprise note, lists frozen while typing, scan start and stop, Bluetooth pair, connect and forget, Airplane mode, wired cable); ten deliberate breakages are caught. Quickshell properties were checked against the Quickshell source. The real behaviour of NetworkManager and BlueZ (joining a real network, a real wrong password, pairing a real device) was **not** seen live | mock + render |
| R26 | Settings: Input group with Keyboard (layouts, typing options, shortcuts) and Mouse & Touchpad pages | Update | Done in code, **not live-tested** | see `git log` (R26) | `InputSettings.js` (176 unit cases), `InputOptionsManager` (30-step service test against a fake Hyprland: apply once, burst, kb_options merge, reload and re-read, failure, hang, recovery, reload event, outside reset), `InputManager` remove and move layout (11-step test), `KeyboardPage`, `PointerPage`; the window test covers 19 pages and 183 behaviours; deliberate breakages are caught. Option names and ranges were read from the Hyprland source. What a real Hyprland does with them (`hyprctl eval`, `hyprctl reload`, `getoption` output) was **not** seen live | mock + render |
| R27 | Battery icon: new look from the battery mockup (Island pill module, Power popup, Power page) | Update | Done in code, **not live-tested** | see `git log` (R27) | `BatteryIcon` redrawn (one rounded body and nub, level fill cut straight, number inside, charging bolt, power saver and low colours, dark and light sets); the Power page shows it larger. The window test loads the page; the look was checked in renders only, not on a real panel | render |
| R28 | Settings: Wi-Fi and Ethernet details (address, DNS, private address, saved password), VPN page, hidden network, hotspot | Update | Done in code, **not live-tested** | see `git log` (R28) | `NetworkSettings.js` (355 unit cases), `NetworkDetailsManager` (51-step service test against a fake `nmcli`: one command at a time, time limit, an address change that breaks the internet is undone, a password never in a command line, a failed hidden join is removed, a missing `nmcli` is reported), `ConnectionDetails`, `VpnPage`, `HiddenNetworkForm`, `HotspotPanel`; the window test covers 20 pages and 225 behaviours; deliberate breakages are caught. The `nmcli` options were read from the NetworkManager source and manual. A real NetworkManager (a real `passwd-file` activation, hotspot, VPN import, the automatic undo) was **not** seen live | mock + render |
| R29 | Settings: many small bugs (Wi-Fi and Bluetooth scans running on in a closed window, typed text lost, times and country code reverting after a restart, no confirmation for Reset or Delete, Export always reporting success, wrong folder on About, overlapping switches, sliders losing the drag) | Issue | Fixed in code, **not live-tested** | see `git log` (R29) | Found by a review of every Settings page. Each fix has a window-test scenario (27 new; the window test now covers 20 pages and 252 behaviours, including real mouse clicks for click-away and the sidebar) and `DndSchedule.formatTime`/`normalizeTime` are unit-tested against the settings file's own time check; undoing each fix makes a test fail. The Export result message (real `FileView` `saved`/`saveFailed`) is in `shell.qml`, which the tests do not load: **not tested** | mock + render |
| R30 | Wi-Fi details sometimes misbehave; review the whole system for bugs | Issue | Fixed in code, **not live-tested** | see `git log` (R30) | Causes found in the details code: a second change while one is applied was dropped (also by leaving a field just before pressing a button); a re-read could reopen a closed panel or replace another one; a re-read threw away typed values; details went stale on connect/disconnect; the panel closed when its network left the scan for a moment; nmcli's 90 s connect wait outlasted DynoShell's 45 s limit, so a change still being started was reported failed and undone; every details read could trigger a Wi-Fi scan. Each fix has a test that fails without it (service test 59 steps, window test 262 checks, NetworkSettings 369 unit cases; 15 deliberate breakages all caught). The system review (services, popups, notifications, settings pages, renders of 8 pages) found no other bug. The password script's cleanup on a stop was checked in its text, **not run** (the sandbox blocked running it) | mock + render |

| R31 | macOS-style lock screen; the island becomes a round padlock pill; lock and unlock animations | Update | Done in code, **off by default, not live-tested** | see `git log` (R31) | `LockScreen.js` (64 unit cases), `LockMotion.js` (50 unit cases), `LockScreenManager` (81-check service test with stand-ins for the session lock, PAM and the system: right and wrong password, a check that never answers, a refused lock, a lock ended by the compositor, crash-recovery state file, power actions only while locked), Settings > Lock Screen (7 window checks); four deliberate breakages (no state file, password not cleared, failures not counted, power actions while unlocked) are caught, the last one only after a check was added for it. `WlSessionLock`, `PamContext` and `ScreencopyView` names and behaviour were read from the Quickshell source; `misc:allow_session_lock_restore` from the Hyprland source. The look and every animation frame were checked in renders only. Real PAM, the real session lock, the desktop copy's timing and key focus were **not** seen live | mock + render |
| R32 | Lock screen missing in Settings; Control Centre > Lock does nothing | Issue | Lock: fixed in code, **not live-tested**; Settings page: **cause not found yet** | see `git log` (R32) | Lock: with `hyprlock` missing, `startDetached()` fails silently (read in the Quickshell source); Lock and Log out now check known programs first and the Control Centre shows the reason (3 new service checks, fail without the fix; dialog checked in renders). Settings page: the page is in the catalogue and loads in the window test; every Quickshell name used by the lock screen exists in Quickshell 0.2.1 and 0.3.0; `shell.qml` was reviewed and compared with qmllint before and after R31. Most likely the running DynoShell is still the old version; waiting for the owner's log | mock + render |
| R33 | Island shows white on the lock screen; make the lock screen the default | Issue + update | Done in code, **not live-tested** | see `git log` (R33) | The pill used the island's colours for the current mode, so in light mode it was a white pill on the dark lock screen (seen in the R31 light renders). It now always uses the dark island colours, blending from the island's own colours as it morphs (2 service checks, one fails without the fix; renders, light and dark, every phase). Default `lockScreenEnabled` is now true (schema and shell; 4 config cases: default, stored off kept, absent, bad value; window test now checks on by default and that off disables Lock now). If the island was white in **dark** mode too, the cause is something else and still open | mock + render |
| R39 | Wi-Fi: Hide details leaves a big empty space | Issue | Fixed in code, **not live-tested** | `0f742fe` | Cause: a Qt `Loader` keeps its last height after it is switched off, and a `Column` keeps its height when none of its children is visible. The details Loaders now hide with `visible: active` and the list row measures only visible children. Window-test steps fail without the fix. **This is the last commit of 0.4.0** | mock + render |
| R39-A | Bluetooth device details | Update | Done, **after 0.4.0** | `6f6be4b` | Details on paired devices: type, address, model, battery, pairing, adapter; rename, trusted, wake, block (Quickshell `BluetoothDevice` properties read in its source). 149 unit cases, 21-check service test, window-test steps; mutations caught | mock + render |
| R39-B | Microphone (red) and screen-recording (orange) dots | Update | Done, **after 0.4.0** | `46f970f` | `PrivacyIndicators.js` (20 cases), `PrivacyManager` (`pactl subscribe`, no polling, gives up with one warning after 4 failures; 9 checks), harness scenario `idle-privacy`. Only DynoShell's own recorder lights the orange dot | mock + render |
| R39-C | Workspaces in the pill module; numbered circle on switch | Update | Done, **after 0.4.0** | `f8d8a85` | `Workspaces.js` (19 cases), `WorkspaceManager` (8 checks), harness scenario `workspaces` (placement, hidden with one workspace, badge size and radius). Real Hyprland events **not** seen | mock + render |
| R39-D | Tray menus in the shell's theme | Update | Done, **after 0.4.0** | `ee5fd99` | `TrayMenu.js` (15 cases), `TrayMenu` with `QsMenuOpener`, harness scenario `tray-menu` (open, submenu, Back, click-away). Real apps' menus **not** seen | mock + render |
| R39-E | Colourful dashboard | Update | Done, **after 0.4.0** | `a2539c2` | Palette checked for colour blindness in dark and light; `DashboardModel.js` 51 checks; popup matrix passes | mock + render |
| R39-F | Settings window redesign (GNOME reference) | Update | Done, **after 0.4.0** | `aa21cfe` | Rows on rounded cards (`BoxedList.js`, 10 cases), centred header, Ctrl+F / Ctrl+PgDown / Ctrl+PgUp; window test 285 checks; renders of 12 pages | mock + render |
| R40-1 | Workspace number too big; badge taller than the idle island; numbers off-centre | Update | Done, **after 0.4.0**, **not live-tested** | `977ac17` | Number 50 % of the capsule; badge = pill height; digits centred by their ink box (`CentredGlyphText`); harness checks the badge size and ink offset ≤ 1 px | mock + render |
| R40-2/3 | Notification centre and banner like the other popups | Update | Done, **after 0.4.0**, **not live-tested** | `a98d57b` | The centre is an island popup (`NotificationsPopup`, IPC `notifications`), the banner morphs out of the resting island (`IslandBanner`); full-screen window removed; scenario `notifications` (11 steps), notification-list test 8 checks; a mutation caught | mock + render |
| R40-4 | Battery icon shorter, terminal separate | Update | Done, **after 0.4.0**, **not live-tested** | `977ac17` | Body 80 units, 3-unit gap, own terminal filled only at 100 % | render |
| R40-7 | Jagged rounded corners (media cover, weather picture...) | Update | Done, **after 0.4.0**, **not live-tested** | `977ac17` | Masks use threshold 0.5 / spread 1.0 with smooth layers (same single pass); the dashboard charts follow the card's rounded corners; zoomed before/after renders | render |
| R40-5/6 | Settings: dropdowns, folding groups, drag-to-reorder, icons, Sound features | Update | Done, **after 0.4.0**, **not live-tested** | see `git log` (R40) | `SettingsDropdown` (list over the page, edge fade, keys; Escape does not close Settings), `SettingsExpander` (search opens it), `SettingsReorderList` (grip drag with a real mouse drag in the test, arrows, remove, locked while writing; `InputManager.moveKeyboardLayoutTo`), 160+ row icons and 11 new icons; `AudioDevicesManager` + `AudioDevices.js` (pactl JSON field names read in pactl's source; 45 unit cases, 12 service checks), window test 321 checks; mutations of the drop, the Escape guard and the page-closed stop are all caught. Real PipeWire **not** seen. Other pages got icons and dropdowns, not new features | mock + render |
| R41-1 | Shortcuts clash with other shortcuts while setting them | Update | Done, **after 0.4.0**, **not live-tested** | see `git log` (R41) | While a field listens Hyprland is put into an empty submap (`dynoshell-capture`, its only bind is Escape; Hyprland's `submap` event tracked; Hyprland's own 30 s timer as a fallback); a clash with another action or with the person's Hyprland config (`hyprctl -j binds`, modifier bits read in `src/input/Keys.hpp`) asks before taking the keys; DynoShell binds carry a description. Submap, timer, dispatch and bind options read in Hyprland's Lua binding source. Service 33 steps, page 24 steps; mutations of the event counting and the start check caught | mock + render |
| R41-2 | Many more accent palettes and richer Appearance | Update | Done, **after 0.4.0**, **not live-tested** | see `git log` (R41) | 66 themes in 8 families (5 classic unchanged), custom colour (hex and hue slider), Surprise me, surface tint, text contrast, dark surfaces; 4 new preferences with defaults and schema checks; `AccentGenerator.js` (OKLCH); 12 409 palette unit cases (contrast of every theme × option × mode); window test 338 checks; mutation of the palette key caught | mock + render |
| R42-1/2 | Workspace number off-centre; circle too big | Update | Done, **after 0.4.0**, **not live-tested** | see `git log` (R42) | Number keeps its size, capsule fits it; capsule height chosen so the ink difference is even (digits exactly centred); workspaces scenario 17 steps | mock + render |
| R42-3 | Control Centre alignment while media plays (screenshot) | Update | Done, **after 0.4.0**, **not live-tested** | see `git log` (R42) | One grid: same inset on all sides, artwork, text and controls on one centre line, progress bar as far below as the inset; media card test 3 checks | mock + render |
| R42-4a | OS logo dropdown: unstable scroll, odd arrow keys; similar bugs | Issue | Fixed, **not live-tested** | see `git log` (R42) | Causes: the wheel at the list's ends fell through to the close-on-outside layer; the ListView's own key navigation and hover both moved the same index, and rows sliding under a resting pointer counted as hover. Fixed in `SettingsDropdown` (used by every dropdown): own cursor, wheel kept, hover only highlights, Page/Home/End/type-ahead. 11 steps with real wheel and key events; the wheel mutation is caught | mock |
| R42-4b | Settings content not proportional in its cards | Update | Done, **not live-tested** | see `git log` (R42) | A test measures every row on every page (130+): space above and below differ by ≤ 1.5 px and are ≥ 6 px; no tiny or giant cards; four mutations caught | mock + render |
| R42-4c/d/e | Keyboard: very rich, the system's language centre, rich input languages | Update | Done, **not live-tested** | see `git log` (R42) | XKB rules and symbols parsed (`XkbRegistry`, `XkbSymbols`, `KeysymNames` from libxkbcommon's keysym table), fcitx5 D-Bus calls read in fcitx5's `dbusmodule.cpp`, `localectl` and `busctl` output read in systemd's source, Hyprland's `kb_variant`, `activewindowv2`, `closewindow`, `activelayout` read in Hyprland's source. Unit: registry 68, symbols 80, locales 53, fcitx 59, layout memory 25, special characters 17; services: input layouts 25, language 21; window test 382 checks (22 new language-centre steps; mutations of the copy and the fcitx5 switch caught). Real fcitx5, polkit, locales and a real keyboard **not** seen | mock + render |
| R43-1 | Wallpaper feature, working perfectly | Update | Done, **not live-tested** | see `git log` (R43) | New Wallpaper page; `WallpaperLayer` makes one background-layer window per screen only while on (checked in the shell start test: 0, then one per screen, then 0); `WallpaperView` decodes once at the screen's pixels, uncached, fades a new picture in and keeps the old one when a file is broken (tested with real PNG files); folder listing with one `find`; per-display pictures and slideshow; banner and Stop for swww/awww/hyprpaper/swaybg/mpvpaper/wpaperd (`pkill -x` of a known name only). `Wallpaper.js` 44 unit cases, wallpaper service 11 checks, Settings window 13 steps. Found and fixed: a broken picture was decoded again on every size change | mock + render |
| R43-2 | Richer Sound; "Dummy Output" detected instead of real sound | Issue + update | Done, **cause on the owner's computer not known yet** | see `git log` (R43) | PipeWire shows "Dummy Output" (`auto_null`) when it has no usable sink: the card's profile is off, WirePlumber or PipeWire is not running, or there is no driver. The page now finds which one (services, `/proc/asound/cards`, card profiles) and offers the fix; plus ports, balance, per-app output, card profiles, test sound and microphone test. pactl JSON field names read from pactl's source. `AudioDevices.js` 105 cases, service 29 checks | mock + render |
| R43-3 | Separate Display from Sound, richer | Update | Done, **not live-tested** | see `git log` (R43) | New Display page: arrangement, mode, rate, scale, rotation, VRR, 10-bit, mirror, on/off, reset, Keep/Revert with 15 s countdown, brightness, night light through hyprsunset (its IPC read in hyprsunset's source). `hl.monitor` fields read in Hyprland's Lua bindings source. `Displays.js` 85 cases, display service 25 checks | mock + render |
| R44-1 | The Wallpapers folder is not read although it exists | Issue | Fixed, **not live-tested** | see `git log` (R44) | Causes: only pictures directly in the folder were listed (`find -maxdepth 1`, no links followed), so a folder of subfolders or a linked folder showed nothing; and the empty field's example text looked like a set folder. Now `find -L` up to 4 levels (hidden folders such as `.thumbnails` left out, at most 2000 pictures), and with no folder set DynoShell looks once for the usual places (the XDG pictures folder and `~/Pictures`, each with `Wallpapers`, `wallpapers`, `Backgrounds`...) and fills the field. Tried with the real `find` on subfolders, a linked file, a linked folder and a hidden folder. `Wallpaper.js` 62 cases, wallpaper service 13 checks | mock + real `find` |
| R44-2 | Date & Time, very rich | Update | Done, **not live-tested** | see `git log` (R44) | Four tabs: clock (12/24-hour, separator, seconds, live preview), date & calendar (9 date styles, Monday or Sunday first, week numbers, world clocks under the calendar), system time (time zone search and change, automatic time, set the date and time by hand; `timedatectl` verbs and `show` fields read in systemd's `timedatectl.c`), world clocks (up to 6, move and remove). The world clocks' offsets are read once and then hourly only while shown. `TimeDate.js` 81 cases, `ClockFormat.js` 50, date-time service 13 checks, Settings window 21 steps | mock + render |
| R44-3 | Power, very rich | Update | Done, **not live-tested** | see `git log` (R44) | Four tabs: battery (large charge, details, other devices' batteries), power mode (automatic Power saver on battery or below a level), notices (low, almost empty, full; test button), when idle (lock, screens off, sleep, sleep only on battery, lock before sleep, hypridle warning). Everything off by default. `IdleMonitor` and UPower properties read in Quickshell's source; Hyprland's `hl.dsp.dpms` read in its Lua dispatcher source. Event-driven: no timer or poll. `PowerRules.js` 83 cases, power automation service 21 checks, lock screen service +3, Settings window 15 steps. Not done: dimming before the screens go off (`brightnessctl` cannot dim relative to the current level without reading it first) | mock + render |
| R44-4 | Tabs on Settings pages with many settings; tidy padding and alignment | Update | Done, **not live-tested** | see `git log` (R44) | A tab bar under the page title on 10 pages; rows above the first tab show on every tab; search opens the right tab; each page remembers its tab; Ctrl+1..9. The even-air check (space above and below each row) now runs on every tab of every page. Catalogue test: every page with tabs has one section per tab, in order | mock + render |
| R45-1 | Parallax effect for the wallpaper | Update | Done, **not live-tested** | see `git log` (R45) | Settings > Wallpaper > Parallax (off by default): the picture is up to 30 % larger than the screen and slides when the workspace changes (workspace 1 at one end, the chosen last workspace at the other), per display, sideways or up and down. `Hyprland.monitorFor()` and `activeWorkspace` read in Quickshell's source; event-driven, one 700 ms animation, no timer. `Wallpaper.js` 78 cases, wallpaper service 16 checks, shell start 41 checks, Settings window +4 steps | mock + render |
| R46-1 | About 12 % CPU with the charger plugged in (0.2 % on battery), measured by the user | Issue | Fixed, **not live-tested** | see `git log` (R46) | Cause: the charging bolt or dot in the idle Island blinked with an endless smooth animation, so the Island was redrawn every screen refresh while the charger was in. Now a 100 ms step timer with the same ease-in-out curve (`PowerRules.blinkPulse`). Popup harness checks the step is at least 100 ms and that nothing runs without a charger; with the old 16 ms step it fails (16 failures). `PowerRules.js` 93 cases | mock + offscreen run |
| R46-2 | Hover on the Settings tab bars not visible | Issue | Fixed, **not live-tested** | see `git log` (R46) | Cause: the shared hover colour is almost the bar's colour (`#25272A` on `#25272B` in the default dark theme). Now the bar's colour tinted 12 % towards the text colour (`ColorMath.hoverOn`). Checked in every theme with every option, light and dark: at least 1.2:1 against the bar | mock |
| R47-1 | CI failing on GitHub since R43 | Issue | Fixed, **reproduced and checked here**, CI result after the push to be confirmed | see `git log` (R47) | Cause: the Settings test (every row in a card has even air) failed on CI only: CI has just the DejaVu fonts, this machine has Inter. Two rows had a font-dependent space above (a text line centred in its box) and a fixed space below: a Sound app row with the "Play ... on" dropdown (9/7 px with DejaVu, 8/7 with Inter, 1.5 px tolerance) and a Wi-Fi row with an enterprise note (10/8). Now the space below copies the space above (`SettingsSlider.topAir`, `SettingsDropdown.bottomAir`, `SettingsListRow.headAir`). Settings window test passes with only DejaVu (CI's fonts, reproduced with `FONTCONFIG_FILE`) and with the local fonts: 23/23 pages, 534 checks each | mock (two font sets) |
| R47-2 | README: more visuals, refreshed text | Update | Done | see `git log` (R47) | 21 new or replaced screenshots rendered from the real QML: calendar, workspaces, tray menu, lock screen, Settings (appearance, wallpaper with parallax, date & time, power, sound, display, keyboard), light and dark. Feature list updated for the features after 0.4.0 | render |
| R38 | Second screen recording: "see the anomalies in the video"; make the system icons less bold | Issue + update | Done in code, **not live-tested** | see `git log` (R38) | Read frame by frame: the recording shows exactly what R36 did (an empty black pill at the end of the unlock, a hard-edged box around the island, the tray bubble left uncovered, a blank pill in the first lock frame) and nothing of R37. Cause: the update steps given after R37 were `git pull` and a restart, but `qs -c dynoshell` runs the copy that `scripts/install.sh` made in `~/.config/quickshell/dynoshell` (read in `install.sh`), so R36 kept running. README now has an Update section and the live check says to run the installer. The volume row shows 87 % in this recording. One R37 weakness the recording still shows: at a faint blur the cover's edges are sharp; it now fades in with a smooth curve up to blur 0.3. Icons: 122 of 136 SVG files thinned (stroke 1.7/1.8 to 1.35/1.4; six filled outline icons and their light variants inset with shapely, before/after sheet rendered); the spinner and solid glyphs (play, music, moon) are unchanged | render + unit |
| R37 | Screen recording of R36: a shadow still stays as the unlock ends; one flicker when locking; the Control Centre volume slider does not work | Issue | Fixed in code, **not live-tested**; volume: **cause not known yet** (logged now) | see `git log` (R37) | Read frame by frame from the recording. Flicker: the first lock frame was see-through, the next one **fully black** (Hyprland draws black under the lock once every surface has drawn, read in its `SessionLockManager.cpp`), then the copy of the desktop arrived. Now a picture of every screen is taken just before the lock (`LockBackdropCapture`, `grabToImage` of a `ScreencopyView` in the shell's own window; that a picture taken in one window shows in another was tried with PySide6 under Xvfb) and the lock surface draws it from its first frame; without it (refused, over 0.6 s, or not loadable) the surface copies its screen as before. Unlock: for about 250 ms after the pill reached the island's size the lock screen still showed an **empty black pill** and a light band under it (the stretched cover from R36). The cover and the pill's shadow now follow the blur (none on the sharp desktop), the blur/zoom/pill finish earlier and the island's content fades back into the pill; the cover takes in the tray bubble (a dark smudge in the recording) and the notification pill; the content in the shrinking pill is cut round (square corners in the recording). Volume: the recording shows "n/a"; the volume code has not changed since 0.3.0-beta.1 and `wpctl` 0.5.18 and 0.5.19 print the same line (read in its source), so the cause is on the system (no output device, or PipeWire not answering). The reason is now logged once and the volume is retried while the Control Centre is open. 26 new lock-screen checks, 6 new volume steps, 2 unit cases; 11 deliberate breakages are all caught. The shell start test also caught two real mistakes in the new code before commit (a picture size of 0 and a Repeater binding loop), both fixed | mock + render |
| R36 | Live: the screen flashes when locking; a shadow stays behind during the unlock morph | Issue | Fixed in code, **not live-tested** | see `git log` (R36) | Flash: Hyprland draws the desktop under a lock surface only until every screen has shown a lock frame, then black (read in Hyprland's `Renderer.cpp` and `SessionLockManager.cpp`); Quickshell shows the lock surfaces at once and the screen copy arrives a frame or two later (read in Quickshell's `session_lock.cpp` and `screencopy/view.cpp`), so our opaque dark placeholder showed first, then the sharp copy, then the blur. Also the blur layer was switched on as the blur began. Now: see-through surface, animation waits for the copy (at most 300 ms), layer always on. Shadow: the cover over the island in the copy was 14 px; the shadow reaches 24 px sideways and 32 px below; the cover now follows the shadow settings and the pill casts the island's shadow (before/after renders). 14 new service checks; 7 deliberate breakages (opaque surface, no wait, placeholder while waiting, layer toggled, 14 px cover, no pill shadow, no time limit) are all caught. The real timing on a screen was **not** seen | mock + render |
| R35 | Release review of every change since 0.3.0-beta.1 | Review | Fixed in code, **not live-tested** | see `git log` (R35) | Two real problems found: Sleep / Restart / Shut Down on the lock screen failed without a word (a refused or failed action is now shown under the field; 2 service checks, both fail without the fix), and turning the lock screen on bound SUPER+L even when `hyprland.lua` gives that key to `hyprlock`, so both lockers started (no key is bound by itself now; window checks changed to match). Also a stale "off by default" comment. Everything else reviewed (lock service, surfaces, Control Centre, Wi-Fi details, scripts) found no bug | mock |
| R34 | Locking from the Control Centre leaves the open island behind the lock | Issue | Fixed in code, **not live-tested** | see `git log` (R34) | The blurred background is a still copy taken as the lock starts, while the Control Centre was still open. `LockScreenManager.lock()` now asks the shell to close the island (`prepareToLock`) while it is open, closing or changing size (`islandBusy`), waits until it settles plus 120 ms for the screen, then locks; never more than 1.5 s. 11 service checks (waits, second press, settles then locks, stuck island locked after the limit with one warning); two deliberate breakages caught. The `islandBusy` binding is in `shell.qml`, which no test loads: **reviewed only** | mock |

R3 interpretation: "attached to idle" was read as the cover and waveform keeping the same sizes and ends of the surface
when it grows into the pill module. If you meant something else (for example a separate media pill), say so.

The master prompt file (`PROMPT-dynoshell-release.md`) is not in the working container any more; these changes follow
the rules recorded in the earlier session notes and this report.

## Live Hyprland checklist (for the owner)

Use a throwaway session or a spare user if possible. The installer touches nothing outside DynoShell's directories
unless you pass an option.

1. `scripts/install.sh --dry-run`, read the plan, then `scripts/install.sh`.
2. `qs -c dynoshell` starts without QML errors in the log. Settings > About shows `DynoShell 0.4.0`.
3. Settings > Notifications: the Mako line says *ok*; if not, press **Add to Mako config**. Send `notify-send test`: exactly one
   banner. Turn Do Not Disturb on: no banner; `notify-send -u critical` still shows one.
4. Settings > Keyboard: assign a shortcut, press it. It must work at once and still work after `hyprctl reload`.
   If a bind fails, the log says so (`hyprctl eval` output).
5. Add a keyboard layout in the Input popup; check `hyprctl devices` shows it.
6. Play and pause a track: the idle Island keeps the circle artwork and waveform; the pill shows the small item; the
   pill text and dashboard take the artwork's colours; repeat with light mode.
7. Change volume with the keys: the HUD follows; `pactl subscribe` appears once in `ps`.
8. Brightness slider on the laptop panel and an external monitor (if any).
9. Press Escape in each popup and in Settings.
10. Reboot with `--autostart`: the shell starts once; the shortcuts work.
11. `scripts/uninstall.sh`, then check the leftovers message.
12. Lock screen: see the two lock-screen items at the end of `docs/TESTING.md` (normal use and crash recovery).

Do not test shutdown/reboot/logout from the Power popup on a session you care about, and use a temporary
`CLIPHIST_DB_PATH` when testing the clipboard.

## Short live check for 0.4.0 (about 10 minutes)

Run this on your own computer after updating to this commit. Stop at the first step that fails and report it; do not
publish then.

1. Update with the commands in the README's "Update" section (`git pull`, then `scripts/install.sh --yes`, then restart;
   `git pull` alone does not change the installed copy), then open Settings > About: it says `DynoShell 0.4.0`.
2. Open and close every popup once (hover the island, click it, open the Control Centre). Nothing looks broken.
3. Control Centre > Lock: the island closes, the screen locks with the padlock pill. Type a wrong password: the
   field shakes and says so. Type the right one: it unlocks and the island comes back.
4. Lock again and press Sleep on the lock screen, then Cancel: nothing happens and the lock stays.
5. Settings > Wi-Fi: open the details of your network; the address and router are shown.
6. Play a song: the island shows the cover; pause it.
7. Switch light / dark mode in the Control Centre once.
8. Open the Control Centre: the volume row shows a percentage and the slider moves the volume. If it says "n/a",
   run `qs log -c dynoshell -t 300 | grep Levels` and `wpctl get-volume @DEFAULT_AUDIO_SINK@` and report what they
   print (this is the one open question from R37).

If all eight are fine, tell Claude "live check passed", or run the publish commands below yourself.

### Extra check for the features after 0.4.0 (not needed to publish 0.4.0)

1. Settings > Bluetooth: press **Details** on a paired device, rename it, then **Hide details**: no empty space.
2. Open an app that records sound (for example a voice recorder or a call): a red dot blinks left of the OS logo.
   Close it: the dot goes.
3. Control Centre > Screen recording: an orange dot blinks at the right end. Stop: it goes.
4. Open windows on two workspaces and switch: the island briefly shows the number in a circle; the open pill shows
   the number and a dot.
5. Right-click a tray icon: the menu uses the shell's colours; a submenu opens with a Back row.
6. Open the System Information dashboard in dark and light mode.
7. Settings: rows sit on cards; Ctrl+F, Ctrl+Page Down and Ctrl+Page Up work.
8. Switch workspace: the circle is as tall as the resting island and the number sits in the middle.
9. `notify-send test "hello"`: the island turns into a card and shrinks back. Click the notification pill (or run
   `qs ipc call island toggle notifications`): the centre opens out of the island; Clear all empties it.
10. Settings > Appearance: the logo is a dropdown; open it, scroll (the edges fade), pick one, press Escape on an open
    list (only the list closes).
11. Settings > Keyboard: drag a layout by its dotted grip below another, then use the arrows; the order follows.
12. Settings > Island: open Fine-tuning; search "date spacing" from another page (the group opens by itself).
13. Settings > Sound: switch the output to headphones, change the microphone volume and mute it, play music
    and change its volume in Apps.
14. Settings > Keyboard: click the Spotlight field and press SUPER+Q (or another key your Hyprland config uses): no
    window closes, the field says Hyprland shortcuts are paused, then DynoShell asks before taking the keys. Press
    Cancel. Click a field again and press Escape: the field stops listening. Then check that your normal Hyprland
    shortcuts work again (for example SUPER+Q closes a window).
15. Settings > Appearance: pick a few swatches from different families in dark and light mode, type a custom colour
    (for example #FF6F61), move the hue slider, and try Surface tint, Text contrast and Dark surfaces.
16. Workspaces: with two or more workspaces open, the focused number sits in the middle of a smaller circle.
17. Play music and open the Control Centre: the artwork, title and controls line up, with even space around them.
18. Settings > Appearance: open the OS logo list, scroll past its top and bottom with the mouse wheel (it stays open),
    press Down/Up/Page Down/End/Home and type "ar" (the cursor follows and stays visible), Enter picks.
19. Settings > Keyboard: the keyboard picture shows your layout; click Shift, AltGr and ISO/ANSI; pick a German or
    French layout chip and see the orange accent keys; click a key and paste (Ctrl+V) somewhere.
20. Settings > Keyboard: search "german no dead", click the result (it shows in the picture), press Add, then switch
    to it with your layout shortcut. Check with `hyprctl getoption input:kb_variant`.
21. Settings > Keyboard > Input methods: with fcitx5 installed the list shows its methods and Turn on/off works;
    without it "Start fcitx5" appears.
22. Settings > Keyboard > System language: pick a language; your polkit agent asks for the password; after a new login
    apps use it. Check with `localectl status`. (Skip this if you do not want to change the system language.)
23. Turn on "Remember the layout for each window", switch layout in one window, focus another and come back.
24. "Layout on the Island": try Code and Icon; the island follows.
25. Settings > Sound with no sound ("Dummy Output"): a banner says why; press its button. Then send me the output of
    `wpctl status`, `pactl list cards short` and `systemctl --user status pipewire wireplumber` if it is still silent.
26. Settings > Sound: pick the headphones port, move Balance left and right while music plays (the volume must not
    jump), press **Play a test sound** and **Test the microphone**.
27. Settings > Display: change the scale, wait 15 seconds without pressing Keep: it goes back. Change it again and
    press Keep. Run `hyprctl reload`: the kept scale comes back by itself.
28. Settings > Display > Night light: turn it on (needs `hyprsunset`), move Warmth, turn it off: the screen colour is
    normal again. If you already run hyprsunset yourself, check that only one is running: `pgrep -a hyprsunset`.
29. Settings > Wallpaper: turn on **Draw the wallpaper**, type your wallpaper folder, click a picture. If swww/awww is
    running, press **Stop** in the banner (and later remove its line from `hyprland.lua`). Try Fit, Dim and a
    slideshow of 5 minutes; with two displays, give one its own picture.
30. Settings > Wallpaper with the folder field empty: it fills itself with your wallpaper folder (for example
    `~/Pictures/Wallpapers`) and shows its pictures, also those in folders inside it. If not, send me the output of
    `ls -la ~/Pictures` and `cat ~/.config/user-dirs.dirs`.
31. Settings pages with many settings now have tabs at the top (Sound, Display, Keyboard, Notifications, Appearance,
    Wi-Fi, Mouse & Touchpad, Wallpaper, Date & Time, Power). Click each tab; search for "balance" and open the result:
    the right tab opens. Ctrl+1, Ctrl+2... also switch tabs.
32. Settings > Date & Time: try 12-hour, Show seconds, another date style, Sunday first and week numbers, and look at
    the island and the calendar. System time: search "tokyo", press Use (your polkit agent asks for the password),
    then set your own zone back. Add two world clocks and open the calendar: they show under it.
33. Settings > Power: the Battery tab shows the charge (and a Bluetooth mouse or headphones, if connected). Notices:
    turn on Low battery notice and press **Send a test notice**: one notification appears. When idle: set Lock the
    screen to 1 minute and leave the computer alone: it locks. Set Turn the screens off to 1 minute: the screens go
    dark and come back when you move the mouse. Set everything back to Never. If you use hypridle, a banner says so.
34. Settings > Wallpaper: turn on Draw the wallpaper, then Parallax > Slide on workspace switch. Switch from
    workspace 1 to 5 and back: the picture slides a little each time and stops. Try Up and down. With a second display,
    each one slides with its own workspace. Turn the switch off: the picture goes back to its normal size.
35. With the charger plugged in, run your CPU script (`bash /tmp/ukur.sh`): it should be far below the 12 % from
    before, and the bolt or dot next to the clock still blinks slowly. In Settings, move the mouse over the tabs of
    a page (for example Wallpaper): the tab under the mouse gets a visible background.

## Draft release notes

See `CHANGELOG.md`, section *0.4.0*. Summary: macOS-style lock screen (on by default) with an island padlock pill and
lock / unlock animations, crash recovery while locked, Control Centre > Lock that reports a missing lock program,
Wi-Fi details race fixes, and two new test layers (the real `shell.qml` started with stand-ins, and a lint of every
component against the shell's own types). Needs Quickshell 0.3.x with its default PAM, session-lock and screencopy
modules. Known limits: single island screen; only the steps above were checked live.

## Commands to publish (only after the live check passes)

Run them one by one in your `dynoshell` folder. They tag commit `0f742fe`, build the archive from that commit, and
return to `main` at the end.

```sh
git tag -a v0.4.0 0f742fe -m "DynoShell 0.4.0"
git checkout v0.4.0
scripts/package.sh dist         # dist/dynoshell-0.4.0.tar.xz + .sha256
git push origin v0.4.0
gh release create v0.4.0 dist/dynoshell-0.4.0.tar.xz dist/dynoshell-0.4.0.tar.xz.sha256 \
  --title "DynoShell 0.4.0" --notes-file docs/RELEASE_REPORT.md
git checkout main
```
