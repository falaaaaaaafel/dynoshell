# Transparency

What DynoShell connects to, what it keeps, what it changes on your computer, what can go wrong, and what nobody has
tried yet. Written for version 1.8.1 and checked against its code.

- [Internet and your data](#internet-and-your-data)
- [What it changes on your computer](#what-it-changes-on-your-computer)
- [Plugins inside Hyprland](#plugins-inside-hyprland)
- [What has been tried, and what has not](#what-has-been-tried-and-what-has-not)

## Internet and your data

There is no account, no telemetry and no advertising. DynoShell opens no network port. It connects in three cases:

| What | When | To whom | What is sent | How to stop it |
|---|---|---|---|---|
| **Weather** | When you open the Weather popup, and its forecast is no longer fresh | [Open-Meteo](https://open-meteo.com) | The place and country in **Settings > Weather**, then the coordinates of that place, and your units | Do not open the popup |
| **Updates** | Once a day, a few seconds after a login and not on a metered connection, and when you press **Check now** | GitHub, this repository | The name `dynoshell-update`; nothing about you or your computer. A newer version is downloaded and tested, and waits for your click | **Settings > Updates > Check once a day** |
| **Cover pictures** | When a music player or a browser names a web address for the cover of what is playing | The address the player names, mostly the music service | An ordinary request for a picture | No switch. A player that names a file on your computer causes no connection |

As with every website, the other side sees your internet address. DynoShell never looks up where you are: the weather is
for Jakarta until you choose a place.

Links open in your browser only when you click them. Programs that DynoShell starts for you, such as LocalSend, and your
apps have connections of their own.

**What stays on your computer, in plain files that are not encrypted:**

- Your settings and reminders, in `~/.config/dynoshell/`. The weather place is one of the settings.
- **Your clipboard history. It is recorded from the start**, when `cliphist` is installed, in your cache folder. Of copied
  files and folders only the place is kept. While the popup is open, the small images are in your runtime folder (in memory)
  and are deleted when it closes. What a
  password manager marks as secret is left out. Turn it off with **Settings > Control Centre > Record clipboard
  history**; **Clear** in the clipboard popup deletes it.
- Screenshots and recordings, in your own Pictures and Videos folders, or the folder you chose in the bar. What is only
  copied, and the still pictures behind the bar, are in your runtime folder (in memory).

**Microphone and camera.** The microphone is only recorded when you turn on **Microphone** for a screen recording, and
for a few seconds by the test in **Settings > Sound**. The sound of the computer is recorded only when you turn that on. DynoShell never uses the camera.

**Recording a window.** Hyprland normally asks which window an app may record. DynoShell starts a separate copy of that
service for its own recorder and answers with the window you clicked, so there is no second question. Only that recorder
can reach the copy, and it ends with the recording. Other apps still have to ask.

**Passwords.** The lock screen hands yours to the system (PAM), and Wi-Fi passwords go to NetworkManager. DynoShell keeps
neither. A saved Wi-Fi password is read only when you ask to see it.

**Bug reports.** `scripts/bug-report.sh` writes a file and sends nothing. Read it before you attach it to an issue.

## What it changes on your computer

DynoShell runs as you, not as an administrator, and lives in your home folder. The installer asks before each of the
steps marked with a star, and `scripts/install.sh --dry-run` only shows what it would do.

| Where | What | The way back |
|---|---|---|
| `~/.config/quickshell/dynoshell` | The program | `scripts/uninstall.sh` moves it to a backup |
| `~/.config/dynoshell` | Your settings, and the files that Hyprland loads | Stays when you uninstall; delete it yourself |
| `~/.local/state/dynoshell` | Backups, earlier versions, built plugins | The same |
| `~/.local/share/dynoshell`, `~/.local/bin/dynoshell-update` | The updater and its copy of the source | The same |
| `~/.config/hypr` ★ | One added line, or DynoShell as your whole Hyprland config | A copy is kept. **Settings > Hyprland** or uninstalling brings your config back |
| `~/.config/mako/config` ★ | Two added sections, so that notifications do not show twice | A copy is kept beside it |
| GTK's settings and `gtk.css` | Only while title bars are on: the side, colours and distance of the buttons in GTK apps | Turned back with the title bars, or **Match apps with their own bar** |

While it runs, it sets Hyprland's options for what you changed in Settings (windows, screens, input). An option you never
touched keeps the value of your own config.

Some choices belong to the whole computer: the time, the time zone, the language and the formats. The system itself does
those and asks for the administrator password when it wants one; DynoShell never sees it.

**Updates** come only from this repository. A stable release is installed only when it matches its published SHA-256 and
passes its own tests, and only after you click. The archive and its SHA-256 come from the same place, so this protects
against a broken download, not against somebody who has taken over the repository. If the new version does not start
within 30 seconds, the old one comes back.

## Plugins inside Hyprland

Two features need a plugin, which is code that runs **inside** Hyprland. A fault in it can end your whole session, with
every open app and unsaved work. **Both are off until you turn them on:**

- **Title bars and faded colours** use a plugin of DynoShell's own ([source](../plugins/titlebars/)). It is built on your
  computer for exactly the Hyprland you have; no ready-made binary comes with DynoShell.
- **Liquid glass for app windows** uses [HyprGlass](https://github.com/hyprnux/hyprglass) when you have it: the work of
  hyprnux, which you install yourself with `hyprpm`. DynoShell did not write it and does not ship it. Without it,
  Hyprland's own blur draws the glass and no plugin is loaded for it.

If Hyprland goes down soon after a plugin was loaded, or its crash report names the plugin, DynoShell leaves that plugin
out at the next login until you press **Try again**, so that one bad plugin does not lock you out. After an update of Hyprland the plugins have to be built again: ours does
that by itself, HyprGlass needs `hyprpm update`.

## What has been tried, and what has not

DynoShell is a hobby project with one maintainer. There is no guarantee and no promised answer time.

| | |
|---|---|
| **In daily use** | One computer: CachyOS, Hyprland 0.57, one external monitor |
| **By hand, in virtual machines** | Hyprland 0.55, 0.56 and 0.57 on NixOS, drawn without a graphics card, so nothing about speed or looks |
| **On every change** | The [automated tests](TESTING.md) on GitHub. They run the real code against stand-ins for Hyprland, the network and the sound server, not on a real desktop |
| **Never** | A second real screen, Hyprland 0.55 and 0.56 on a real graphics card, uwsm, Fedora, Ubuntu, Debian, openSUSE, ARM |

[TESTING.md](TESTING.md#tried-in-a-real-hyprland) has the details, and the [changelog](../CHANGELOG.md) names the bugs that
were found, including DynoShell's own. If you use it on something from the last row, an
[issue](https://github.com/falaaaaaaafel/dynoshell/issues) that says how it went helps, also when all is well.
