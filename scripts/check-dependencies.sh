#!/usr/bin/env bash
set -u

check_command() {
    local name="$1"
    local required="$2"
    if command -v "$name" >/dev/null 2>&1; then
        printf 'FOUND   %-22s %s\n' "$name" "$(command -v "$name")"
    elif [[ "$required" == "required" ]]; then
        printf 'MISSING %-22s required for shell launch\n' "$name"
        return 1
    else
        printf 'OPTIONAL %-21s not found\n' "$name"
    fi
}

printf 'Morph Shell dependency report\n'
printf '=============================\n'
status=0
check_command qs required || status=1
check_command dbus-monitor optional || true
check_command makoctl optional || true
check_command notify-send optional || true
check_command lspci optional || true
check_command xdg-open optional || true
check_command qmllint optional || true

if command -v qs >/dev/null 2>&1; then
    printf '\nQuickshell version output:\n'
    qs --version 2>&1 | head -n 3 || true
fi

printf '\nThis script only detects dependencies. It does not install packages or change system files.\n'
exit "$status"
