<div align="center">

# DynoShell

**A dynamic-island desktop shell for Hyprland, written in QML on [Quickshell](https://quickshell.org).**

A compact island that morphs into a dashboard, Spotlight, control centre, calendar, weather, power menu,
notification centre and a full Settings app, with light and dark themes and an accent that follows your music.

[![CI](https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml/badge.svg)](https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml)
[![License: GPL v3+](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
![Version](https://img.shields.io/badge/version-1.4.0-brightgreen)
![Status](https://img.shields.io/badge/status-stable-brightgreen)
![Hyprland](https://img.shields.io/badge/Hyprland-0.55%2B%20(Lua%20config)-58e1ff)
![Quickshell](https://img.shields.io/badge/Quickshell-0.3.x-6c5ce7)
![Qt](https://img.shields.io/badge/Qt-6.12-41cd52)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
  <img alt="DynoShell: the island with a playing cover, the pill bar, the system dashboard, the notification centre and the weather popup" src="docs/images/hero-light.png">
</picture>

<sub>Screenshots are rendered from the real QML with sample data. See [Status](#status) for what has and has not
been run on a live desktop.</sub>

**[Read the user manual](docs/MANUAL.md)**: every feature, every popup and every Settings option, step by step.

</div>

## Features at a glance

Each line links to its chapter in the [user manual](docs/MANUAL.md).

| Feature | What you get |
|---|---|
| [The Island](docs/MANUAL.md#the-island) | A clock pill that opens into a bar of buttons; workspace, waveform, timer and notification pills beside it; a volume and brightness level bar; a mini media player |
| [Control Centre](docs/MANUAL.md#control-centre) | Power buttons, media, volume and brightness, Wi-Fi and Bluetooth tiles with their lists, Do Not Disturb, Caffeine, screenshot, screen recording, night light |
| [Calendar](docs/MANUAL.md#calendar) | Month view, reminders with repeat, alerts and colours, a timer and a stopwatch, analog world clocks |
| [Weather](docs/MANUAL.md#weather) | Now, hourly and the week ahead from Open-Meteo, no API key |
| [System Dashboard](docs/MANUAL.md#system-dashboard) | Memory, storage, battery, processor, network, temperature and load at a glance |
| [Notifications](docs/MANUAL.md#notifications) | Banners on the Island, a grouped notification centre, per-app mute, a Do Not Disturb schedule |
| [Spotlight](docs/MANUAL.md#spotlight) | Apps, a calculator and commands, chosen with the arrow keys |
| [Input popup](docs/MANUAL.md#input-popup) | Keyboard layouts, clipboard history and emoji |
| [Power popup](docs/MANUAL.md#power-popup) | Battery level, time left and power modes |
| [Lock screen](docs/MANUAL.md#lock-screen) | A large clock, your picture, a password field and now playing over a blurred desktop |
| [Settings window](docs/MANUAL.md#using-the-settings-window) | 29 pages in seven groups, search with Ctrl+F, profiles, export and import |
| [Look and Shell pages](docs/MANUAL.md#settings-look-and-shell) | Appearance, Wallpaper, Icons, Windows, Island & Popups, Control Centre, Notifications, Lock Screen, Weather |
| [Connections and Devices pages](docs/MANUAL.md#settings-connections-and-devices) | Wi-Fi, Bluetooth, Network, VPN, Display, Sound, Keyboard, Mouse & Touchpad, Power |
| [General and Computer pages](docs/MANUAL.md#settings-general-and-computer) | Date & Time, Ringtones (sound packs, alarms, quiet hours), Accessibility, Updates, Backup & Reset, About, and the shortcut editor |
| [Command line and shortcuts](docs/MANUAL.md#command-line-and-shortcuts) | `qs ipc` commands for every popup and toggle, and keyboard shortcuts you set in Settings |
| [Files, troubleshooting, glossary](docs/MANUAL.md#troubleshooting-and-faq) | Where everything is stored, answers to common problems, and the words the manual uses |

## Highlights

- **The island.** A clock and date pill that grows and shrinks smoothly. Hover it and it becomes a rounded box; when a
  player has a track, its cover sits on the left end and becomes a rounded square on hover, and a waveform pill
  moves to the right of the island. Small pills beside it show the workspaces, the tray and the notifications;
  each can be turned off in Settings with a live preview.
- **Colours from your music.** While media plays, every popup and Settings take their accent from the cover art
  (contrast-checked) and glide back to your chosen theme when it stops.
- **Popups for everything.** System dashboard, Spotlight (apps, calculator, commands, arrow-key selection), calendar,
  weather (Open-Meteo, no API key), power menu, emoji and clipboard history, and a Control Centre with Wi-Fi,
  Bluetooth, media, volume and brightness (including external monitors), screenshot, screen recording, Do Not Disturb,
  Caffeine and more.
- **Notifications.** Its own banner and notification centre on top of [Mako](docs/MAKO.md), both inside the island
  (a new notification turns the island into a card; the centre opens out of it like the other popups), with grouping, per-app
  mute, actions and a Do Not Disturb schedule. Lists dissolve softly at the edges when they scroll.
- **A macOS-style lock screen** (on by default, can be turned off): a large clock, your picture, a password field and
  now-playing over a blurred copy of the desktop. While locked the island turns into a round pill with a padlock;
  the shackle snaps shut on lock and pops open on unlock. See [Lock screen](#lock-screen).
- **Reminders and world clocks in the Calendar** (new in 1.0). Add a reminder with the + button: a title, notes, a
  time or all day, repeat, an early alert and a colour. At its time a notification appears with **Snooze 10 min** and
  **Done**; reminders missed while the computer was off are shown once at the next start. Days with reminders get
  coloured dots. World clocks are small analog faces (light by day, dark by night) whose hands move with a red second
  hand, using one timer only while the Calendar is open.
- **Ringtones, alarms and a timer** (new). Six sound packs made for DynoShell from maths (Glass, Wood, Bubbles,
  Bells, Kalimba, Aurora), each with 17 sounds: notifications, reminders, alarms, the charger, low battery, lock and
  unlock, a wrong password, USB devices, screenshots and more. Choose a tone per event or per app, or a file of your
  own; keep quiet in Do Not Disturb, in quiet hours or while an app is full screen (alarms always ring). Alarms with
  days, a gentle rise in volume and snooze ring on the Island, also on the lock screen. The Calendar has a timer and a
  stopwatch, and a small pill beside the Island counts down with **Snooze** and **Stop**. Sounds play with
  `pw-play` or `paplay`; nothing runs while nothing plays.
- **Rounder cards** (new). Cards inside popups, Settings and the lock screen keep rounded corners (at least 14 px,
  rows inside them at least 10 px) instead of turning square where the corners are nested.
- **Polished popups** (new in 1.0). Every popup was checked in light and dark at two scales: clearer empty and error
  states, no text below 11 px, compact Wi-Fi and Bluetooth tiles, and popups that fit their content.
- **Workspaces and privacy dots** (new in 1.0). A small pill left of the island shows every workspace that holds a
  window (the focused one as its number, the others as dots; click one to switch), and the island briefly becomes a
  numbered circle when you switch.
  A slowly blinking red dot means an app is using a microphone; an orange one means DynoShell is recording the screen.
- **Your wallpaper, drawn by DynoShell** (new in 1.0, off by default): a picture per display or one for all,
  a folder of pictures as thumbnails, fill / fit / tile, dimming, a slideshow, and a **parallax** effect: the picture
  slides a little when you switch workspace. Another wallpaper program running at the same time is detected and can be
  stopped from Settings.
- **Rich Mouse & Touchpad page** (new in 1.0): five tabs with pictures that act each change out once. Give each
  mouse or touchpad its own speed and scrolling; touchpad **gestures** (swipe for workspaces, swipe up or down for the
  Control Centre, Spotlight or the dashboard, pinch to zoom; all off until chosen) with fine-tuning; drag lock and
  three-finger drag; **cursor size and theme** with a picture of each installed theme's arrow, hide while typing or
  when still, and **Find my cursor**; and a **test area** that lights the mouse buttons, checks double-clicks and
  measures scrolling.
- **Rich Connections pages** (new in 1.0): Wi-Fi, Bluetooth, Network and VPN each open with a status card (the
  network in use and its signal, connected devices and battery, online or offline, the active VPN). Sort Wi-Fi A to Z
  and hide weak networks; hide nameless Bluetooth devices, set how long this computer stays visible and whether others
  may ask to pair; switch NetworkManager's internet check; see and remove every saved connection; import a VPN file
  found in Downloads in one click.
- **Rich Date & Time and Power pages** (new in 1.0): 12/24-hour clock with seconds, nine date styles, week numbers,
  world clocks under the calendar, time zone and automatic time; battery details and other devices' batteries,
  automatic Power saver on battery, low and full battery notices, and lock / screens off / sleep when idle.
- **Accessibility** (new in 1.0): screen zoom with a shortcut, larger and bold text in
  Settings, colour filters for colour blindness, greyscale and invert, the Island flashing for notifications, key
  repeat and reduced motion on one page.
- **DynoShell as your Hyprland config** (new in 1.4, only if you say yes). Screens, keyboard, shortcuts, windows, login
  apps and environment variables are all set in Settings, with no config file to write. Your old config is kept: screens,
  keyboard and variables are copied from it, 20 seconds show whether everything works, and one button brings it back at
  any time. Your own lines go into `custom.lua`.
- **Title bars like macOS for every app** (new in 1.3, off at first). Red closes, yellow minimises to a pill beside the
  Island, green opens a menu with halves, quarters, fullscreen, floating, always on top and other workspaces. DynoShell
  builds its own small Hyprland plugin for them on your computer. Settings itself is an ordinary window too: float it,
  tile it, minimise it.
- **Window management in full** (new in 1.3). A group of five Settings pages with over 230 options, each with a picture of
  what it does: how new windows open, gaps, corners up to Hyprland's own limit, gradient and living borders, coloured shadows, glow, blur, the
  Dwindle, Master, Scrolling and Monocle layouts, focus and groups. 19 complete **styles** go on with one click and off
  again with another. **Rules** are made by picking an open app; single **workspaces** and screens, panels and the
  scratchpad have settings of their own; every animation has its curve, also one you draw; **Gaming** and **Power saver**
  take effects off by themselves; and 130 **shortcuts** move, size and place windows with keys or the mouse. Only what
  you change is sent, and an arrow beside each row gives it back to your own config.
- **Keyboard practice** (new in 1.0): remap Caps Lock, Alt, Super and Ctrl with built-in options, a key tester, a
  typing speed test with your last 20 results as a chart, and a cheat sheet of every shortcut you can filter by
  holding a modifier. Every Settings page opens with a small picture that plays once when you change something.
- **Updates in one click** (new in 1.0): Settings > Updates checks once a day (never on a metered connection),
  downloads and self-tests a new version in the background, shows what is new and waits for **Update now** or **At
  next login**. Only from this GitHub repository over HTTPS; release archives must match their SHA-256; your settings
  are backed up first; if the new version does not start within 30 seconds the old one comes back by itself; **Go
  back** keeps the last 3 versions. Stable releases by default, or follow the main branch. In a terminal:
  `dynoshell-update`.
- **16 icon styles** (new in 1.0): Settings > Icons switches every DynoShell icon (except the battery and the logo)
  between [Lucide](https://lucide.dev) and 15 built-in open-source styles: Phosphor (five weights), Material Rounded,
  Fluent, Tabler (lines or filled), Solar, Heroicons, Iconoir and Hugeicons. Change single icons on their own, to
  another style's drawing or a picture of your own, and take app icons in Spotlight, the tray and notifications from
  any installed icon theme (Papirus, Adwaita...). Toggles show an off icon while off.
- **76 monochrome OS logos** for the island (Arch, Fedora, Debian, Ubuntu, NixOS, Apple, Windows 11 and many more),
  tinted to match the theme.
- **Light and dark**, over 60 accent themes in eight colour families plus your own custom colour, surface tint, high contrast and a graphite dark style, adjustable sizes and motion, shadows in the theme colour, black or your own, and a reduced-motion mode.
- **Keyboard shortcuts for every action**, assigned in Settings and applied to Hyprland through `hyprctl eval`
  (Lua config, Hyprland 0.55+).
- **Settings that survive upgrades.** Versioned, migrated, validated, with export/import and named profiles.
  The Settings window uses GNOME-style rounded cards in seven groups (Look, Windows, DynoShell, Connections, Devices, General,
  This computer); Ctrl+F searches, Ctrl+Page Down / Ctrl+Page Up change page.
  Long choices are dropdowns, advanced settings fold away, keyboard layouts are reordered by dragging, and long
  pages have tabs. Sound picks the output and input device and sets each app's volume (and fixes the "Dummy Output"
  problem in one click); Display arranges your monitors and sets resolution, refresh rate, scale and night light.
- **Light on resources.** No permanent polling: volume follows `pactl subscribe`, brightness is polled slowly and only
  when a backlight exists, workspace changes and idle times come from Hyprland's own events, and timers and processes
  stop when nothing needs them. Always-on indicators (charging, microphone, recording) blink in small steps instead of
  redrawing on every screen refresh. On battery and idle the shell itself used about 0.2 % CPU in the owner's
  measurement.
- **A careful installer.** Interactive or `--yes`, with `--dry-run`, backups, and an uninstaller that lists what it
  leaves behind. Nothing outside DynoShell's own directories changes unless you opt in.

## Gallery

The screenshots follow your light or dark mode on GitHub.

<table>
  <tr>
    <td align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings-light.png" alt="Settings window, Appearance page with the accent themes"></picture><br><sub>Settings: over 60 accent themes in eight families</sub></td>
  </tr>
</table>

### Popups

<table>
  <tr>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-popup-control-centre-dark.png"><img src="docs/images/manual-popup-control-centre-light.png" alt="Control Centre with power buttons, media, sliders and quick tiles"></picture><br><sub>Control Centre</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-popup-spotlight-dark.png"><img src="docs/images/manual-popup-spotlight-light.png" alt="Spotlight with the search field and category chips"></picture><br><sub>Spotlight</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-popup-input-dark.png"><img src="docs/images/manual-popup-input-light.png" alt="Input popup, keyboard layouts page"></picture><br><sub>Input: layouts, clipboard and emoji</sub></td>
  </tr>
  <tr>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/dashboard-dark.png"><img src="docs/images/dashboard-light.png" alt="System dashboard"></picture><br><sub>System dashboard</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/notifications-dark.png"><img src="docs/images/notifications-light.png" alt="Notification centre"></picture><br><sub>Notification centre</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/weather-dark.webp"><img src="docs/images/weather-light.webp" alt="Weather popup"></picture><br><sub>Weather</sub></td>
  </tr>
  <tr>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/calendar-dark.png"><img src="docs/images/calendar-light.png" alt="Calendar with reminders and analog world clocks"></picture><br><sub>Calendar with reminders and moving world clocks</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/tray-menu-dark.png"><img src="docs/images/tray-menu-light.png" alt="Tray menu in the shell style"></picture><br><sub>Tray menus in the shell style</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/workspaces-dark.png"><img src="docs/images/workspaces-light.png" alt="The workspace pill left of the resting island: the focused workspace as its number, the others as dots"></picture><br><sub>Workspace pill beside the island</sub></td>
  </tr>
</table>

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/island-pills-dark.png"><img src="docs/images/island-pills-light.png" alt="Workspace pill, the island with a cover, the waveform pill and the notification pill; below, the workspace switch number as a circle and as a capsule for two digits" width="70%"></picture><br><sub>The pills around the island: workspaces, the island with a cover, the new waveform pill and notifications. Below: the number shown on a workspace switch, centred exactly, a capsule for two digits.</sub></p>

### Lock screen

<p align="center"><img src="docs/images/lock-screen.png" alt="Lock screen: large clock, now playing, picture and password field over a blurred desktop" width="80%"></p>

### Settings

<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-island-dark.png"><img src="docs/images/settings-island-light.png" alt="Island page: Around the Island, with a live preview and a switch for each pill and sign" width="70%"></picture><br><sub>Island: a live preview of the pills; each part slides away when you turn it off</sub></p>

<table>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-wifi-dark.png"><img src="docs/images/settings-wifi-light.png" alt="Wi-Fi page with a status card for the network in use"></picture><br><sub>Wi-Fi: a status card, sort the list A to Z, hide weak networks</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-bluetooth-dark.png"><img src="docs/images/settings-bluetooth-light.png" alt="Bluetooth page, Adapter tab"></picture><br><sub>Bluetooth: how long this computer stays visible, pairing requests</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-network-dark.png"><img src="docs/images/settings-network-light.png" alt="Network page, Saved connections tab"></picture><br><sub>Network: every saved connection, filtered by kind</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-vpn-dark.png"><img src="docs/images/settings-vpn-light.png" alt="VPN page, Add a VPN tab with files found in Downloads"></picture><br><sub>VPN: files found in Downloads, imported in one click</sub></td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-pointer-mouse-dark.png"><img src="docs/images/settings-pointer-mouse-light.png" alt="Mouse and Touchpad page, Mouse tab with the mouse picture"></picture><br><sub>Mouse: speed, acceleration, buttons, and each mouse on its own</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-pointer-gestures-dark.png"><img src="docs/images/settings-pointer-gestures-light.png" alt="Mouse and Touchpad page, Gestures tab"></picture><br><sub>Gestures: swipe and pinch, three or four fingers, fine-tuning</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-pointer-cursor-dark.png"><img src="docs/images/settings-pointer-cursor-light.png" alt="Mouse and Touchpad page, Cursor tab with theme cards"></picture><br><sub>Cursor: size, themes with their own arrow, Find my cursor</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-pointer-test-dark.png"><img src="docs/images/settings-pointer-test-light.png" alt="Mouse and Touchpad page, Test tab"></picture><br><sub>Test: buttons light up, double-click check, scroll meter</sub></td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-wallpaper-dark.png"><img src="docs/images/settings-wallpaper-light.png" alt="Wallpaper page, Parallax tab"></picture><br><sub>Wallpaper, with parallax on workspace switch</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-datetime-dark.png"><img src="docs/images/settings-datetime-light.png" alt="Date and Time page, World clocks tab"></picture><br><sub>Date & Time: world clocks</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-icons-dark.png"><img src="docs/images/settings-icons-light.png" alt="Icons page, Style tab with the 16 icon styles as cards"></picture><br><sub>Icons: 16 styles, each drawn on its card</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-icons-catalogue-dark.png"><img src="docs/images/settings-icons-catalogue-light.png" alt="Icons page, Catalogue tab with the Wi-Fi icon drawn as in Tabler"></picture><br><sub>Icons: change one icon to another style's drawing</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-ringtones-dark.png"><img src="docs/images/settings-ringtones-light.png" alt="Ringtones page, Sounds tab with the sound packs in families"></picture><br><sub>Ringtones: 30 sound packs, 24 ringtones, 60 alert sounds, alarms, quiet hours</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/calendar-timer-dark.png"><img src="docs/images/calendar-timer-light.png" alt="The Calendar's timer card with the time left, a bar, Pause, +1 min and Cancel"></picture><br><sub>Calendar: a timer and a stopwatch</sub><br><br><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/clock-pill-dark.png"><img src="docs/images/clock-pill-light.png" alt="The clock pill beside the Island: a timer counting down, and an alarm ringing with Snooze and Stop"></picture><br><sub>The clock pill: a timer, and an alarm with Snooze and Stop</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-about-dark.png"><img src="docs/images/settings-about-light.png" alt="About page, DynoShell tab: the developer falaaaaaaafel with Open profile, DynoShell on GitHub, the seven project badges and what is new in 1.2.0"></picture><br><sub>About: who makes DynoShell, the project's badges and what is new (new in 1.1)</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-ringtones-list-dark.png"><img src="docs/images/settings-ringtones-list-light.png" alt="Ringtones page, Ringtones tab: ringtones grouped by mood, First Light ticked, Sunroom playing"></picture><br><sub>Ringtones: 24 long ringtones by mood, with play and a tick (new in 1.2)</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-ringtones-alerts-dark.png"><img src="docs/images/settings-ringtones-alerts-light.png" alt="Ringtones page, Alerts tab: 60 alert sounds in groups, one playing"></picture><br><sub>Alerts: 60 single sounds for any event (new in 1.2)</sub></td>
    <td align="center" width="50%"></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-power-dark.png"><img src="docs/images/settings-power-light.png" alt="Power page, Battery tab"></picture><br><sub>Power: battery, power mode, notices, idle</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-sound-dark.png"><img src="docs/images/settings-sound-light.png" alt="Sound page"></picture><br><sub>Sound: devices, ports, balance, apps</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-display-dark.png"><img src="docs/images/settings-display-light.png" alt="Display page with the monitor arrangement"></picture><br><sub>Display: arrangement, resolution, night light</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-keyboard-dark.png"><img src="docs/images/settings-keyboard-light.png" alt="Keyboard page with the layout picture"></picture><br><sub>Keyboard: layouts, input methods, languages</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-accessibility-dark.png"><img src="docs/images/settings-accessibility-light.png" alt="Accessibility page, Vision tab with the zoom lens picture"></picture><br><sub>Accessibility: zoom, larger and bold text, colour filters, visual alerts</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-windows-dark.png"><img src="docs/images/settings-windows-light.png" alt="Windows page, New windows tab with a mini desktop"></picture><br><sub>Windows: how new ones open, layouts, focus, groups, shortcuts</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-windows-styles-dark.png"><img src="docs/images/settings-windows-styles-light.png" alt="Window Look page, Styles tab with ready-made looks"></picture><br><sub>Window Look: complete styles with one click</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-shadows-dark.png"><img src="docs/images/settings-shadows-light.png" alt="Appearance page, Shadows tab with a shadow in the theme colour"></picture><br><sub>Shadows in the theme colour, black, white or your own</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-window-titlebar-dark.png"><img src="docs/images/settings-window-titlebar-light.png" alt="Window Look page, Title bar tab with two windows that have red, yellow and green buttons"></picture><br><sub>Window Look: title bars like macOS for every app</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-workspaces-dark.png"><img src="docs/images/settings-workspaces-light.png" alt="Workspaces page with a mini desktop"></picture><br><sub>Workspaces: a layout and look of their own</sub></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-hyprland-dark.png"><img src="docs/images/settings-hyprland-light.png" width="50%" alt="Hyprland page, Config tab with the button Use DynoShell's config"></picture><br><sub>Hyprland: DynoShell as the config, startup apps, environment</sub></td>
  </tr>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-keyboard-practice-dark.png"><img src="docs/images/settings-keyboard-practice-light.png" alt="Keyboard page, Test and practice tab with the key tester and the typing speed test"></picture><br><sub>Keyboard: key tester and typing speed test</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-popups-dark.png"><img src="docs/images/settings-popups-light.png" alt="Popups page with a picture of the popup under the Island"></picture><br><sub>Every page opens with a picture of what it sets</sub></td>
  </tr>
</table>

## Status

`1.4.0` is the current **stable** release. It can be your whole Hyprland config, on top of the shadows in the theme
colour and the window management in full of 1.3.0; see [the changelog](CHANGELOG.md#140---2026-12-24). Features marked
*new in 1.0* were added after the 0.4.0 release candidate.
Everything is verified by 130 groups of automated checks (CI runs them all, with none skipped): static validation, unit tests of the pure JavaScript, headless Qt Quick tests of the real QML against
stand-in services, a test that starts the real `shell.qml`, a lint of every component against the shell's own types,
and a sandboxed installer test. The release is tagged only after the owner's run of the
[live checklist](docs/RELEASE_REPORT.md#live-hyprland-checklist-for-the-owner) on a real Hyprland session.
[docs/RELEASE_REPORT.md](docs/RELEASE_REPORT.md) lists exactly what was tested and at which level. Please report
anything that goes wrong.

Developed on CachyOS (Arch). Other distributions are untested; see [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md).

## Requirements

| Required | Notes |
|---|---|
| Hyprland **0.55+** with the **Lua** config (`hyprland.lua`) | `hyprlang` configs are not supported |
| Quickshell **0.3.x** on Qt **6.12** | provides the `qs` command |
| A Wayland session | one island on the primary screen; multi-monitor is not implemented yet |

Everything else is optional and only disables the feature that needs it (Mako for notifications, `grim` and
`wf-recorder` for screenshots and recording, `wpctl` and `brightnessctl` for the sliders, `cliphist` for clipboard
history, and so on). Run `scripts/check-dependencies.sh` for a report; it installs nothing.

## Install

```sh
git clone https://github.com/falaaaaaaafel/dynoshell.git
cd dynoshell

scripts/check-dependencies.sh      # report only
scripts/install.sh --dry-run       # shows what would happen, changes nothing
scripts/install.sh                 # installs to ~/.config/quickshell/dynoshell
```

Start it with `qs -c dynoshell --no-duplicate`, or run it straight from the checkout with
`qs --path "$PWD" --no-duplicate`. To remove it again: `scripts/uninstall.sh`.

### Update

`qs -c dynoshell` runs the installed copy in `~/.config/quickshell/dynoshell`, not the checkout, so `git pull` alone
changes nothing that runs. Pull, install again (your settings are kept and the previous install is backed up), then
restart DynoShell:

```sh
cd dynoshell
git pull
scripts/install.sh --yes
qs kill -c dynoshell; hyprctl eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
```

`--yes` only skips the questions; it never adds the optional extras (Hyprland config, autostart, Mako, `hyprland.lua`)
unless you pass their options.

From the first install that has it, **Settings > Updates** does all of this for you (it keeps its own private copy of
the source in `~/.local/share/dynoshell`, so your clone is left alone). The same from a terminal:

```sh
dynoshell-update              # check, download and self-test; installs nothing
dynoshell-update --apply      # install what is ready and restart DynoShell
dynoshell-update --status     # what is installed and what is ready
dynoshell-update --rollback   # go back to the version before
```

It needs `python3` (and `git` to follow the main branch).

`scripts/install.sh --help` lists the opt-in extras (`--hyprland-config`, `--autostart`, `--mako`, `--add-to-hyprland`, `--yes`). Details are
in [Run](#run) below.

## Documentation

| | |
|---|---|
| [User manual](docs/MANUAL.md) | every feature and every Settings option, how to use them, troubleshooting |
| [Architecture](docs/ARCHITECTURE.md) | responsibilities, popup lifecycle, invariants |
| [Testing](docs/TESTING.md) | what each check proves, and what needs a live session |
| [Mako integration](docs/MAKO.md) | notification setup |
| [Compatibility](docs/COMPATIBILITY.md) | supported and untested systems, minimum versions |
| [Roadmap](docs/ROADMAP.md) | feature status and what comes next |
| [Release report](docs/RELEASE_REPORT.md) | what was tested, at which level, and the live checklist |
| [Changelog](CHANGELOG.md) | what changed in each version |

## Contributing

Bug reports and live-session test results are the most useful help right now. Please read
[CONTRIBUTING.md](CONTRIBUTING.md) first; it explains how to run the tests and what a good report contains.
Security issues: see [SECURITY.md](SECURITY.md).

## License

GPL-3.0-or-later. See [LICENSE](LICENSE) and [NOTICE](NOTICE) for bundled third-party material (OS logos from Simple
Icons and Font Logos; each logo is a trademark of its owner and only identifies the operating system). UI icons are
based on [Lucide](https://lucide.dev) (ISC licence).

---

## Run

Installed with the interactive installer or run from a checkout (see [Install](#install)). The installer copies the
shell (without tests and development files), keeps a timestamped backup of the previous install and carries your
`settings.json` over. On a first install it asks whether DynoShell may be your Hyprland config; the old one is kept and
comes back with one button in **Settings > Hyprland**, or in a text console with
`sh ~/.config/quickshell/dynoshell/scripts/hyprland-config.sh back`. Only if you agree (or pass the option) does it
also write `~/.config/dynoshell/autostart.lua`, append the DynoShell sections to your Mako config
(backup kept) and add one `dofile` line to `hyprland.lua` (backup kept).

`MacTahoe-blue` (see `//@ pragma IconTheme` in `shell.qml`) is a **system** icon theme used for tray and application
icons. It is not bundled; install it from your distribution or change the pragma.

## Control from the command line

DynoShell is controlled through Quickshell's IPC. **Always name the instance**: a bare `qs ipc call ...` talks to
the default config, which is not DynoShell. Installed copy: `qs -c dynoshell ...`; running from a checkout:
`qs -p /path/to/dynoshell ...`.

```sh
qs -c dynoshell ipc call island toggle spotlight
qs -c dynoshell ipc call island toggle control-centre
qs -c dynoshell ipc call island close
qs -c dynoshell ipc call toggles caffeine        # also: dnd, screenshot, recording, darkmode
qs -c dynoshell ipc call lock lock               # lock the screen (hyprlock while the lock screen is off)
qs -c dynoshell ipc call pointer find            # Find my cursor: the cursor grows for a moment
qs -c dynoshell ipc call hyprland use            # DynoShell as the Hyprland config, then "Keep this?"; also: back
```

In Spotlight, Up and Down select a result (active after the first press); Enter opens the selected one.

Popup names: `dashboard`, `spotlight`, `calendar`, `weather`, `power`, `input`, `control-centre`.

### Keyboard shortcuts (Hyprland with a Lua config)

DynoShell supports the Lua configuration of Hyprland 0.55+ only (`~/.config/hypr/hyprland.lua`).
**Settings > Keyboard** assigns a shortcut to each action (click the field and press the keys). The shell then

1. binds it in the running Hyprland with `hyprctl eval 'hl.bind(...)'` (and re-applies all of them after a
   `hyprctl reload`), and
2. writes `~/.config/dynoshell/keybinds.lua` (`$XDG_CONFIG_HOME` is honoured).

When DynoShell is your Hyprland config (**Settings > Hyprland**), that is all. With a config of your own, add one line
to `hyprland.lua` to keep the shortcuts after a restart:

```lua
dofile(os.getenv("HOME") .. "/.config/dynoshell/keybinds.lua")
```

The shell also starts with Hyprland if you add it there:

```lua
hl.on("hyprland.start", function () hl.exec_cmd("qs -c dynoshell --no-duplicate") end)
```

(Check the exact event and function names against the Hyprland wiki for your version; they changed during the
0.5x series.) If Hyprland rejects a shortcut or does not answer, the Settings page shows the error with a **Try again**
button and the shortcut stays saved. A shortcut needs SUPER, CTRL or ALT. While a shortcut field listens, DynoShell
pauses Hyprland's own shortcuts (an empty submap called `dynoshell-capture`), so keys that Hyprland uses reach the
field; Escape cancels, and Hyprland leaves the pause by itself after 30 seconds if DynoShell stops. You can also type a
shortcut, for example `SUPER+space`, and press Enter. If another action or your own Hyprland config already uses the
keys, DynoShell asks before it takes them; taking keys from your config turns that Hyprland shortcut off while
DynoShell uses them (a Hyprland reload brings it back once DynoShell no longer does).

## Notifications (Mako)

DynoShell draws its own banner and notification centre from what Mako currently holds. To stop Mako drawing a second banner, append
`config/mako-dynoshell.conf` to your Mako config; see [docs/MAKO.md](docs/MAKO.md).

## Lock screen

*Settings > Lock Screen > Use DynoShell lock screen* (on by default; a settings file that already turned it off
keeps it off). While it is on, locking (Control Centre > Lock, the "Lock screen" shortcut, `ipc call lock lock`)
uses DynoShell's lock screen; turned off, it runs `hyprlock` as before. No key is bound by itself, so a SUPER+L that
your `hyprland.lua` gives to another locker keeps working. To lock with a key, choose one on the same page or in
Settings > Keyboard (for example SUPER+L, after removing that key from `hyprland.lua` if it is bound there; two binds
on one key would start two lock programs).

While it is on, DynoShell locks the screen itself:

- The lock is Wayland's session lock (`ext-session-lock-v1`, through Quickshell's `WlSessionLock`): while it holds,
  no window is shown or gets input, on every screen.
- Your normal login password is checked by the system (PAM, the `login` configuration in `/etc/pam.d`). The typed
  text goes straight to PAM: it is never stored, logged or put on a command line. Several wrong passwords in a row may
  make the system pause attempts (for example `pam_faillock`); the lock screen then shows the system's message.
- The picture is `~/.face` if it exists, otherwise your initials. The full name comes from `getent passwd`.
- Sleep, Restart and Shut Down ask for confirmation first. There is no IPC command to unlock: only the password does.

**If DynoShell stops while the screen is locked**, the screen stays locked (that is the point of a session lock) and
Hyprland shows its own warning. Before locking, DynoShell turns on Hyprland's `misc:allow_session_lock_restore` and
writes `$XDG_RUNTIME_DIR/dynoshell-lock-state`, so a restarted DynoShell locks again at once and asks for the
password. To restart it: press Ctrl+Alt+F3, log in, run

```sh
hyprctl --instance 0 eval 'hl.exec_cmd("qs -c dynoshell --no-duplicate")'
```

and go back to your desktop with Ctrl+Alt+F1 (or the number it was on).

## Clipboard history and privacy

*Settings > Control Centre > Record clipboard history* (on by default) runs two `wl-paste --watch` processes that
hand every copy (text and images) to `cliphist`, which stores it **unencrypted** in your cache directory. Copies
that a password manager marks with the `x-kde-passwordManagerHint` type are never stored. If you already run your
own `wl-paste --watch cliphist store` (for example from `hyprland.lua`), DynoShell notices and does not start a
second one. Turn the switch off to stop recording; use the Clear button in the Input popup to delete history.

## Idle HUD and mini media

The idle Island shows a level bar when volume or brightness changes. While a media player has a track (playing or
paused) the idle surface grows to show a round cover on its left end, with the usual clock beside it (hovering shows
the same layout, scaled), and a small **waveform pill** appears right of the Island (click it for the Control Centre;
its bars only move while music plays). The pill module gets the cover and the waveform on its ends.
The gap between the cover and the surface edge is *Cover padding* in Settings. When *Colours from the artwork* is on,
the pill-module and dashboard content colours glide to an accent taken from the current artwork. All of this can be
switched off in *Settings > Island & Popups*.

## Preferences

Preferences edited in the Settings window are saved (debounced, atomic) to
`~/.config/dynoshell/settings.json` (`$XDG_CONFIG_HOME` is honoured), outside the install directory, so upgrades
never touch them. `scripts/install.sh` copies a `settings.json` from an older install location once. The file is
versioned (`schemaVersion`), migrated and validated on load; values out of range are clamped to their default.
*Settings > Backup & Reset* resets to defaults, exports/imports a settings file (profiles are not part of it) and keeps named profiles.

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
assets/icons/                 UI icons (one white copy, tinted per theme)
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

CI runs with only the DejaVu fonts installed, while DynoShell uses your system's default sans-serif font. To check
the layout with CI's fonts on your own computer, point fontconfig at a config that lists only DejaVu (see
[docs/TESTING.md](docs/TESTING.md#fonts)).

## Known limitations

- One Island for the primary screen; no per-monitor instances or hot-plug handling.
- Hyprland with the **Lua config** only (0.55+). From a `hyprland.conf`, DynoShell can take over as the config
  (**Settings > Hyprland**). Notifications are Mako-oriented.
- Weather uses the public Open-Meteo API (no key); it needs network access.
