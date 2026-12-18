#!/usr/bin/env bash
set -euo pipefail

CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
TARGET="$CONFIG_HOME/quickshell/dynoshell"
STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
BACKUP_ROOT="$STATE_HOME/dynoshell/backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$BACKUP_ROOT/dynoshell-uninstalled-$STAMP-$$"

if [[ ! -e "$TARGET" ]]; then
    echo "DynoShell configuration not found: $TARGET"
    exit 0
fi

if [[ "${1:-}" != "--yes" ]]; then
    printf 'Move %s to backup (no user data will be deleted)? [y/N] ' "$TARGET"
    read -r answer
    case "$answer" in
        y|Y|yes|YES) ;;
        *) echo "Cancelled."; exit 0 ;;
    esac
fi

mkdir -p "$BACKUP_ROOT"
mv -- "$TARGET" "$BACKUP"
echo "Configuration moved to: $BACKUP"
echo "No user files were permanently deleted."
