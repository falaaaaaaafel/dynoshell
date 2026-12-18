#!/usr/bin/env bash
set -euo pipefail

SOURCE_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET_PARENT="$CONFIG_HOME/quickshell"
TARGET="$TARGET_PARENT/dynamic-island-lab"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_ROOT="$STATE_HOME/morph-shell/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$BACKUP_ROOT/dynamic-island-lab-$STAMP-$$"

if ! command -v qs >/dev/null 2>&1; then
    echo "Quickshell (qs) was not found. Install a build compatible with your Qt version first." >&2
    exit 1
fi

mkdir -p "$TARGET_PARENT" "$BACKUP_ROOT"
STAGING="$(mktemp -d "$TARGET_PARENT/.dynamic-island-lab-staging.XXXXXX")"
cleanup() { [[ -d "$STAGING" ]] && rm -rf -- "$STAGING"; }
trap cleanup EXIT

cp -a "$SOURCE_ROOT/." "$STAGING/"

if [[ -e "$TARGET" ]]; then
    mv -- "$TARGET" "$BACKUP"
    echo "Previous configuration backed up to: $BACKUP"
fi

if mv -- "$STAGING" "$TARGET"; then
    echo "Installed Morph Shell source to: $TARGET"
    echo "User data was not migrated or deleted. Review the backup before removing it."
else
    if [[ -d "$BACKUP" && ! -e "$TARGET" ]]; then
        mv -- "$BACKUP" "$TARGET"
        echo "Install failed; previous configuration restored." >&2
    fi
    exit 1
fi

trap - EXIT
