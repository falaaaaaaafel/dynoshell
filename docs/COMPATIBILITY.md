# Compatibility matrix

## Current verified baseline

| Target | Status | Notes |
|---|---|---|
| CachyOS / Arch-derived | Development target | User's primary environment; runtime testing must be performed there |
| Hyprland / Wayland | Primary target | Source uses Quickshell Wayland/layer-shell APIs |
| Quickshell 0.3.x | Source baseline | Verify exact build against installed Qt ABI |
| Qt 6.12.x | Source baseline reported in development context | Runtime ABI must match Quickshell package |

## Not yet validated

| Target | Status | Required work |
|---|---|---|
| Fedora | Not tested | Install dependency and runtime validation |
| Ubuntu | Not tested | Quickshell packaging/module availability and runtime validation |
| Debian | Not tested | Quickshell/Qt package availability and runtime validation |
| openSUSE | Not tested | Dependency and runtime validation |
| Other wlroots compositors | Not tested | Layer-shell behavior and input-region validation |
| GNOME Wayland | Not tested | Layer-shell/window policy compatibility assessment |
| KDE Plasma Wayland | Not tested | Layer-shell/window policy compatibility assessment |
| X11 | Not supported/verified | Current architecture relies on Wayland-specific APIs |
| ARM64 | Not tested | Quickshell/Qt build and dependency availability |

## Minimum versions

What the code relies on. "Verified" would mean run live; nothing below has been run on a live system by the
developers of this release candidate, so each line states where the requirement comes from.

| Component | Needed | Source of the requirement |
|---|---|---|
| Hyprland | 0.55 or newer, **Lua configuration** (`hyprland.lua`); a hyprlang `hyprland.conf` is only read once, when DynoShell takes over as the config (1.4.0) | `hyprctl eval` / `hl.bind` / `hl.unbind` (Hyprland wiki); API names not run live |
| Quickshell | 0.3.x | development baseline |
| Qt | 6.12.x | development baseline |
| Mako | 1.8 or newer | `makoctl list`, `history`, `mode -a/-r`, `invoke` appear in the 1.8 man page; `list -j` is not documented there (see docs/MAKO.md) |
| cliphist | any; `list -fields` is used when supported, otherwise plain `cliphist list` | fallback in `InputManager` (mock level) |
| `ps` (procps) | any | detects a clipboard watcher you already run |

## Hardware and display matrix

No claims are made yet for Intel, AMD or NVIDIA performance, fractional scaling, portrait displays, mixed-DPI displays, or hot-plug behavior. The existing source creates a single Island composition. A multi-monitor implementation requires a screen identity/configuration model and shared service ownership before it can be considered supported.

## External programs

`scripts/check-dependencies.sh` reports which of these are installed, and *Settings > About* lists the missing ones
(`CapabilityManager`, which runs `command -v` once at start-up). Only `qs` is required; the others disable
just the feature listed.

| Program | Used for |
|---|---|
| `hyprctl`, `hyprlock`, `hyprshutdown` | Keyboard layouts, lock, log out |
| `systemctl`, `systemd-inhibit` | Shut down / restart / sleep, Caffeine |
| `getent` | Full name on the DynoShell lock screen (the user name is shown without it) |
| `makoctl`, `dbus-monitor` | Notification list, dismiss, DND, live updates (Mako only) |
| `wl-paste`, `wl-copy`, `cliphist` | Clipboard history, screenshot copy |
| `grim`, `wf-recorder`, `pactl` | Screenshot, screen recording, microphone source |
| `pw-play` (PipeWire) or `paplay` (PulseAudio) | Ringtones, alarms and event sounds. `udevadm` (systemd) is also watched for USB plug sounds while they are on |
| `wpctl`, `brightnessctl` | Control Centre volume and brightness sliders, the volume and brightness keys (PipeWire/WirePlumber; backlight device) |
| `playerctl` | The media keys (play, next, previous) as DynoShell shortcuts |
| `ddcutil` | Brightness slider also drives external monitors over DDC/CI. Needs the `i2c-dev` kernel module and access to `/dev/i2c-*` (usually the `i2c` group). Monitors are probed once (it takes seconds); each is scaled to its own maximum. Unverified on real hardware |
| `lspci` | GPU name in the System Dashboard |
| `localsend` | Optional LocalSend toggle |
| `g++`, `pkg-config` and Hyprland's headers (part of the `hyprland` package on Arch; they read those of `glslang`) | Building the title bars of app windows, only when they are turned on. Hyprland 0.55, 0.56 and 0.57 |
| `gsettings` | The side of the window buttons in GTK apps, only while title bars are on. GTK 4 reads it through a desktop portal; without one it reads `settings.ini`, which DynoShell writes too |
| `python3` | Settings > Updates and `dynoshell-update` (also its self-test) |
| `git` | Updates that follow the main branch |

The `MacTahoe-blue` icon theme named in `shell.qml` is a system theme and is not bundled.

Weather uses the public Open-Meteo HTTP API (via `WeatherManager`); it needs network access.

## Runtime ABI

The lock screen needs Quickshell's PAM, session-lock (`ext-session-lock-v1`) and screencopy modules. They are built
by default; a Quickshell package built without them cannot load the lock screen. In that case turn off *Settings >
Lock Screen > Use DynoShell lock screen* and lock with `hyprlock`.

Quickshell is linked to a specific Qt build. A Quickshell binary built against a different Qt minor/patch ABI may fail or crash after system upgrades. Use a package built for the installed Qt version and follow the distribution's Quickshell rebuild instructions. Do not treat a successful QML static check as ABI validation.
