#!/usr/bin/env bash
set -euo pipefail

SOURCE_ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET_PARENT="$CONFIG_HOME/quickshell"
TARGET="$TARGET_PARENT/dynoshell"
LEGACY_TARGET="$TARGET_PARENT/dynamic-island-lab"      # name used before DynoShell
USER_CONFIG="$CONFIG_HOME/dynoshell"                   # settings.json, profiles, exports
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_ROOT="$STATE_HOME/dynoshell/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$BACKUP_ROOT/dynoshell-$STAMP-$$"

if ! command -v qs >/dev/null 2>&1; then
    echo "Quickshell (qs) was not found. Install a build compatible with your Qt version first." >&2
    exit 1
fi

mkdir -p "$TARGET_PARENT" "$BACKUP_ROOT" "$USER_CONFIG"
STAGING="$(mktemp -d "$TARGET_PARENT/.dynoshell-staging.XXXXXX")"
cleanup() { [[ -d "$STAGING" ]] && rm -rf -- "$STAGING"; }
trap cleanup EXIT

cp -a "$SOURCE_ROOT/." "$STAGING/"
rm -rf -- "$STAGING/.git"

# Preferences live in $USER_CONFIG/settings.json, outside the source tree, so an
# upgrade never touches them. Older versions wrote settings.json next to
# shell.qml; carry such a file over once (never overwrite an existing one).
MIGRATED_SETTINGS=0
if [[ ! -f "$USER_CONFIG/settings.json" ]]; then
    for old in "$TARGET/settings.json" "$LEGACY_TARGET/settings.json"; do
        if [[ -f "$old" ]]; then
            cp -p -- "$old" "$USER_CONFIG/settings.json"
            MIGRATED_SETTINGS=1
            break
        fi
    done
fi

if [[ -e "$TARGET" ]]; then
    mv -- "$TARGET" "$BACKUP"
    echo "Previous configuration backed up to: $BACKUP"
fi

if mv -- "$STAGING" "$TARGET"; then
    echo "Installed DynoShell source to: $TARGET"
    echo "Preferences: $USER_CONFIG/settings.json"
    if [[ "$MIGRATED_SETTINGS" == 1 ]]; then
        echo "Existing preferences were carried over from the previous location."
    fi
    if [[ -e "$LEGACY_TARGET" ]]; then
        echo "Note: the old directory $LEGACY_TARGET is untouched; remove it once you are happy."
    fi
    echo "Nothing was deleted. Review the backup before removing it."
else
    if [[ -d "$BACKUP" && ! -e "$TARGET" ]]; then
        mv -- "$BACKUP" "$TARGET"
        echo "Install failed; previous configuration restored." >&2
    fi
    exit 1
fi

trap - EXIT
