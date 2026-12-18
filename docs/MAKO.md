# Mako integration

DynoShell reads Mako's notification list and draws its own banner and
history. Without further setup Mako would also draw its own banner, so every
notification would appear twice.

## Hide Mako's banners

1. Append `config/mako-dynoshell.conf` to `~/.config/mako/config`.
2. Run `makoctl reload`.

The shell then runs `makoctl mode -a dynoshell` when it starts and
`makoctl mode -r dynoshell` when it exits. In that mode Mako marks
notifications `invisible` (tracked, not drawn). Closing the shell restores
Mako's banners.

Turn the behaviour off in Settings → Notifications-related options
("Hide Mako's own banners") or by setting
`notificationSuppressDaemonBanners` to `false`.

## Notes

- Requires a Mako version that supports `invisible` and `makoctl mode -a/-r`.
  This has not been verified against a running Mako in the development
  sandbox; check `makoctl mode` while the shell runs.
- Do Not Disturb uses a different mode (`do-not-disturb`); the two modes can
  be active together.
- If the dynoshell section is missing from the Mako config, the setting has
  no visible effect and banners are still duplicated.
