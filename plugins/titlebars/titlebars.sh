#!/bin/sh
# Brings DynoShell's title bars into the running Hyprland (TitleBarManager.qml).
#   titlebars.sh up [again]   builds them when needed and loads them
#   titlebars.sh down         takes the bars away; the plugin stays, and does nothing
#
# `up` says what it is doing, one word per line, and ends with "ready" or with
# "problem <kind> <details>":
#   building, loading, ready
#   problem build <exit code of build.sh>   problem load <what Hyprland said>
#   problem crashed                          problem hyprland
#   problem login (an older plugin that must stay until the session ends)
#
# After a crash that the title bars may have had a part in they are only loaded
# when a person asks for it (`again`; ../guard.sh).
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
wanted=$(cat "$here/VERSION")
name=titlebars
# shellcheck source=plugins/guard.sh
. "$here/../guard.sh"

running() { ask dynotitlebars state; }
version() { running | value version; }

build() {
    echo building
    rm -f "$dir/titlebars.so"
    beside nice -n 19 sh "$here/build.sh" "$dir" "$abi" > "$state/build.log" 2>&1
    code=$?
    [ $code -eq 0 ] || problem build $code
}

load() {
    echo loading
    mark_loading
    # hyprctl fails when Hyprland did not answer, at a busy login say: that is no
    # refusal, and no reason to build again.
    for _ in 1 2 3; do
        said=$(hyprctl plugin load "$dir/titlebars.so" 2>&1)
        answered=$?
        [ "$(running | value version)" = "$wanted" ] && return 0
        [ $answered -ne 0 ] || break
    done
    rm -f "$state/trying"
    return 1
}

up() {
    mkdir -p "$state" || problem load "cannot write to $state"

    info=$(ask version -j)
    abi=$(printf '%s\n' "$info" | value abiHash)
    [ -n "$abi" ] || abi=$(printf '%s\n' "$info" | value commit)
    [ -n "$abi" ] || problem hyprland

    now=$(running)
    if [ "$(printf '%s\n' "$now" | value version)" = "$wanted" ]; then
        echo ready
        settled version
        return
    fi

    if [ "${1:-}" = again ]; then
        forget_crash
    elif crashed; then
        problem crashed
    fi

    # Bars of another DynoShell version.
    path=$(printf '%s\n' "$now" | value path)
    # Up to version 4 they could stay on a window that was out of sight (an app
    # in the tray, say) when they were taken out, and Hyprland before 0.57 would
    # crash as soon as that window came back: these stay until the next login.
    if [ -n "$path" ] && [ "$(printf '%s\n' "$now" | value version | tr -dc 0-9)" -lt 5 ] 2> /dev/null; then
        case "$(printf '%s\n' "$info" | value version)" in 0.55*|0.56*) problem login ;; esac
    fi
    # Off first: what the bars still wanted to do is done before their code goes.
    [ -z "$path" ] || { hyprctl dynotitlebars off; hyprctl plugin unload "$path"; } > /dev/null 2>&1

    dir=$state/$(printf '%s' "$abi" | tr -c 'A-Za-z0-9._-' '_')-$wanted
    fresh=no
    [ -s "$dir/titlebars.so" ] || { build; fresh=yes; }
    # A library of Hyprland may have changed without a new number.
    load || { [ $fresh = no ] && build && load; } || problem load "$said"

    echo ready

    drop_others "$dir"
    settled version
}

# Hyprland that still answers has not crashed.
down() {
    [ -z "$(ask dynotitlebars off)" ] || rm -f "$state/trying"
}

case "${1:-}" in
    up) up "${2:-}" ;;
    down) down; exit 0 ;;
    *) echo "usage: titlebars.sh up [again] | down" >&2; exit 2 ;;
esac
