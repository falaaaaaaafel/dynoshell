<div align="center">

# DynoShell

**A dynamic island and a complete desktop shell for [Hyprland](https://hypr.land), made with [Quickshell](https://quickshell.org).**

[![CI](https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml/badge.svg)](https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml)
[![License: GPL v3+](https://img.shields.io/badge/license-GPL--3.0--or--later-blue.svg)](LICENSE)
![Version](https://img.shields.io/badge/version-1.7.1-brightgreen)
![Status](https://img.shields.io/badge/status-stable-brightgreen)
![Hyprland](https://img.shields.io/badge/Hyprland-0.55%2B%20(Lua%20config)-58e1ff)
![Quickshell](https://img.shields.io/badge/Quickshell-0.3.x-6c5ce7)
![Qt](https://img.shields.io/badge/Qt-6.12-41cd52)

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.webp">
  <img alt="The Island with the pills beside it, and the Control Centre, the Calendar and the Weather popup" src="docs/images/hero-light.webp">
</picture>

**[Install](#install)** · **[User manual](docs/MANUAL.md)** · **[What's new](CHANGELOG.md)**

</div>

A small pill at the top of the screen shows the time. Click it and it opens into everything else: Control Centre,
calendar, weather, notifications, search, and a Settings window for the whole desktop. No config file to write.

## Features

- **[The Island](docs/MANUAL.md#the-island)** with the battery in it and pills beside it for workspaces, tray, music,
  timers and notifications, in three shapes: squircle, notch or round.
- **[Popups](docs/MANUAL.md#popups)**: Control Centre, Calendar with reminders and a timer, Weather, System Dashboard,
  Spotlight search, clipboard and emoji, Power.
- **[Notifications](docs/MANUAL.md#notifications)** on the Island and in a grouped centre, with Do Not Disturb.
- **[Lock screen](docs/MANUAL.md#lock-screen)** with a large clock and what is playing, over the blurred desktop.
- **[Look](docs/MANUAL.md#settings-look-and-shell)**: light and dark, over 60 accent themes or the colours of the music
  that plays, 16 icon styles, wallpaper with parallax, and liquid glass if you like it.
- **[Windows](docs/MANUAL.md#settings--windows)**: gaps, corners, borders, shadows, blur, animations and layouts from
  Settings, 20 ready styles, rules made by clicking an open app, title bars like macOS.
- **[Liquid glass for app windows](docs/MANUAL.md#settings--liquid-glass)**: panes that bend the light at their rim, drawn by
  [HyprGlass](https://github.com/hyprnux/hyprglass) if you install it, or by Hyprland itself.
- **[Screenshots and screen recordings](docs/MANUAL.md#screenshot-and-recording-bar)** of the screen, a window or an area, with
  one bar; recordings are MP4.
- **[Shortcuts](docs/MANUAL.md#settings--keyboard--shortcuts-the-shortcut-editor)** for every action and any app, set by
  pressing the keys.
- **[Your computer](docs/MANUAL.md#settings-connections-and-devices)**: Wi-Fi, Bluetooth, VPN, displays, sound, keyboard,
  touchpad gestures, power, accessibility, and [sounds and alarms](docs/MANUAL.md#settings--ringtones).
- **[Updates with one click](docs/MANUAL.md#settings--updates)**, tested before they are installed, and a way back.

Nothing polls while idle: everything follows events, and timers stop when nothing needs them.

<table>
  <tr>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/dashboard-dark.webp"><img src="docs/images/dashboard-light.webp" alt="System Dashboard"></picture><br><sub>System Dashboard</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/notifications-dark.webp"><img src="docs/images/notifications-light.webp" alt="Notification centre"></picture><br><sub>Notifications</sub></td>
    <td align="center" width="33%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/manual-popup-spotlight-dark.webp"><img src="docs/images/manual-popup-spotlight-light.webp" alt="Spotlight"></picture><br><sub>Spotlight</sub></td>
  </tr>
</table>

<table>
  <tr>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark.png"><img src="docs/images/settings-light.png" alt="Settings, Appearance page"></picture><br><sub>Settings: colours</sub></td>
    <td align="center" width="50%"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-windows-styles-dark.png"><img src="docs/images/settings-windows-styles-light.png" alt="Settings, Window Look page, Styles tab"></picture><br><sub>Settings: window styles</sub></td>
  </tr>
  <tr>
    <td align="center" colspan="2"><img src="docs/images/lock-screen.png" alt="Lock screen" width="70%"><br><sub>Lock screen</sub></td>
  </tr>
</table>

<sub>Pictures are drawn by the real code with sample data. Every page has its picture in the [manual](docs/MANUAL.md).</sub>

## Requirements

- Hyprland **0.55 or newer** in a Wayland session. DynoShell can be your whole Hyprland config, or run beside your own
  **Lua** config (`hyprland.lua`). A `hyprland.conf` is kept and replaced only if you agree.
- Quickshell **0.3.x**, built for the installed Qt **6.12**.

Everything else is optional: a missing program only turns off what needs it.
[The list](docs/MANUAL.md#what-you-need) says which program does what.

## Install

```sh
git clone https://github.com/falaaaaaaafel/dynoshell.git
cd dynoshell
scripts/check-dependencies.sh      # what is there and what is missing; installs nothing
scripts/install.sh                 # asks before each step; --dry-run only shows them
```

Start it with `qs -c dynoshell --no-duplicate`. The installer asks before it touches your Hyprland or Mako config, and
keeps a copy of everything it replaces.

**Update:** **Settings > Updates**, or `dynoshell-update` in a terminal. **Remove:** `scripts/uninstall.sh`; your old
Hyprland config comes back.

## Documentation

| | |
|---|---|
| [User manual](docs/MANUAL.md) | every feature and every setting, commands for the terminal, troubleshooting |
| [Notifications with Mako](docs/MAKO.md) | how DynoShell and Mako work together |
| [Compatibility](docs/COMPATIBILITY.md) | systems, versions, and the optional programs |
| [Transparency](docs/TRANSPARENCY.md) | what it connects to, keeps and changes, and what is untested |
| [Architecture](docs/ARCHITECTURE.md) and [Testing](docs/TESTING.md) | for people who read or change the code |

## Transparency

- **Internet:** no account and no telemetry. It asks Open-Meteo for the weather of the place you set when you open that
  popup, GitHub for updates once a day, and loads the cover of what is playing when the player names a web address.
- **On your computer**, not encrypted: your settings, and the clipboard history, which is recorded until you turn it off.
- **Your files:** it lives in your home folder, never runs as an administrator, asks before it touches your Hyprland or
  Mako config, and keeps a copy of what it replaces.
- **Plugins:** title bars, faded colours and HyprGlass run inside Hyprland, where a fault can end your session. They are off
  until you turn them on, and are left out after a crash.
- **Tested** in daily use on one computer, and in virtual machines. Several screens were tried mostly with virtual ones.

**[The whole story](docs/TRANSPARENCY.md)**

## Limits

- One Island at a time: it is on the screen you work on, and a blurred picture of it on the others.
- Hyprland only. Notifications come from [Mako](docs/MAKO.md).
- Made on CachyOS (Arch). Other systems are untested.

## Help

Something is wrong? Open an [issue](https://github.com/falaaaaaaafel/dynoshell/issues) and attach the file this
writes. It holds no names, networks or places:

```sh
bash ~/.config/quickshell/dynoshell/scripts/bug-report.sh
```

[CONTRIBUTING.md](CONTRIBUTING.md) explains how to change something, [SECURITY.md](SECURITY.md) how to report a security
problem.

## License

GPL-3.0-or-later, see [LICENSE](LICENSE). [NOTICE](NOTICE) lists the bundled icons and logos; each OS logo is a trademark
of its owner. The default icons are based on [Lucide](https://lucide.dev) (ISC).

DynoShell is made with the help of AI ([Claude](https://claude.com/claude-code)).
