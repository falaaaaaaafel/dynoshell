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

## Hardware and display matrix

No claims are made yet for Intel, AMD or NVIDIA performance, fractional scaling, portrait displays, mixed-DPI displays, or hot-plug behavior. The existing source creates a single Island composition. A multi-monitor implementation requires a screen identity/configuration model and shared service ownership before it can be considered supported.

## Runtime ABI

Quickshell is linked to a specific Qt build. A Quickshell binary built against a different Qt minor/patch ABI may fail or crash after system upgrades. Use a package built for the installed Qt version and follow the distribution's Quickshell rebuild instructions. Do not treat a successful QML static check as ABI validation.
