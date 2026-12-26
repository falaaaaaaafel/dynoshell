#!/bin/sh
# What the scripts that load a plugin into the running Hyprland have in common
# (titlebars/titlebars.sh, hyprglass/hyprglass.sh). They set `name`, the name of
# the plugin's file and of its folder in DynoShell's state, and read this file.
#
# Nothing is loaded again after a crash that the plugin may have had a part in,
# until a person asks for it: otherwise a login could crash for ever.
#   $state/trying   the session it was loaded in, for the first half minute
#   $state/loaded   the session it was loaded in last

: "${name:?}"

state=${XDG_STATE_HOME:-$HOME/.local/state}/dynoshell/$name
session=${HYPRLAND_INSTANCE_SIGNATURE:-none}

# One value of a JSON object with one value per line, or a short one.
value() { sed -n 's/.*"'"$1"'": *"\([^"]*\)".*/\1/p' | head -n 1; }

# hyprctl fails when Hyprland is too busy to answer (loading a plugin makes it
# draw everything again): the question is asked again.
ask() {
    tries=0
    until answer=$(hyprctl "$@" 2>/dev/null); do
        tries=$((tries + 1))
        [ $tries -lt 6 ] || return 1
        sleep 1
    done
    printf '%s\n' "$answer"
}

# DynoShell stops the script when the plugin is not wanted any more. A shell
# notices only between two commands, so the long ones run beside it.
child=
trap '[ -z "$child" ] || kill "$child" 2>/dev/null; left && rm -f "$state/trying"; exit 1' TERM INT HUP
beside() {
    "$@" &
    child=$!
    wait "$child"
    set -- $?
    child=
    return "$1"
}

# This session ended the ordinary way (a logout): Hyprland takes its lock file
# away first thing, and leaves it when it crashes. With the whole folder gone
# nobody can tell.
sessions=${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr
lock=$sessions/$session/hyprland.lock
[ -e "$lock" ] || lock=
left() { [ -n "$lock" ] && [ -d "${lock%/*}" ] && [ ! -e "$lock" ]; }

problem() { echo "problem $*"; exit 1; }

# Hyprland ended soon after the plugin was loaded, or its report of a crash has
# it in the list of what was running.
crashed() {
    if [ -f "$state/trying" ] && [ "$(cat "$state/trying")" != "$session" ]; then
        # Logged out and in again within the half minute: that session's folder
        # is still there, and its lock file is not.
        last=$sessions/$(cat "$state/trying")
        [ -d "$last" ] && [ ! -e "$last/hyprland.lock" ] || return 0
        rm -f "$state/trying"
    fi
    [ -f "$state/loaded" ] || return 1
    find "${XDG_CACHE_HOME:-$HOME/.cache}/hyprland" -maxdepth 1 -name 'hyprlandCrashReport*.txt' -newer "$state/loaded" -exec \
        awk -v name="$name" '/^Backtrace:/ { on = 1 } /^Log tail:/ { on = 0 } on && $0 ~ "dynoshell/" name "/.*" name "\\.so" { found = 1 } END { exit !found }' {} \; -print 2>/dev/null | grep -q .
}

forget_crash() { rm -f "$state/trying" "$state/loaded"; }

mark_loading() {
    printf '%s\n' "$session" > "$state/trying"
    printf '%s\n' "$session" > "$state/loaded"
}

# Built for other versions: not needed any more.
drop_others() {
    for old in "$state"/*/"$name.so"; do
        [ "$old" = "$1/$name.so" ] || [ ! -f "$old" ] || rm -rf -- "${old%/"$name.so"}"
    done
}

# Half a minute without a crash: the next start may load it by itself. The
# command says something while Hyprland still has the plugin.
settled() {
    [ -f "$state/trying" ] || return 0
    # In short steps: Hyprland ends at a logout and leaves this script behind,
    # and the next login must not take that for a crash.
    waited=0
    while [ "$waited" -lt "${DYNOSHELL_PLUGIN_SETTLE:-30}" ] && ! left; do
        beside sleep 1
        waited=$((waited + 1))
    done
    left || [ -n "$("$@")" ] || return 0
    rm -f "$state/trying"
}
