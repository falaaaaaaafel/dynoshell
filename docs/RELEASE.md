# Release engineering status

## Current artifact

This archive is a stabilization milestone of the existing Dynamic Island project. It is not a production release candidate yet.

## Safe installation

1. Stop the current Quickshell instance.
2. Extract the archive to a temporary directory.
3. Run `scripts/check-dependencies.sh`.
4. Review the source and run static/unit checks.
5. Run `scripts/install.sh` only when ready.

The installer:
- does not use root privileges;
- requires `qs` to exist;
- stages a copy beside the target;
- moves an existing installation into `$XDG_STATE_HOME/morph-shell/backups` (or the default state directory);
- installs the new tree only after staging succeeds;
- does not install system packages or alter system services.

The uninstaller moves the config directory to a backup location. It does not permanently delete user data.

## Release blockers

Do not label this project production-ready until:

- Quickshell runtime and QML lint checks run against the exact Qt ABI;
- the popup/notification/morph regression suite passes on Hyprland;
- Settings UI and persistent schema-backed configuration exist;
- multi-monitor state isolation and hot-plug are implemented and tested;
- optional dependencies have capability detection/fallbacks;
- installation, update, rollback and uninstallation are tested on each claimed distribution;
- idle and expanded resource usage are measured and published.
