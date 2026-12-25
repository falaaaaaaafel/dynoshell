#!/bin/sh
# HyprGlass, a Hyprland plugin by hyprnux, for Settings > Liquid Glass
# (HyprGlassManager.qml). A person installs it with hyprpm; this loads it.
#   hyprglass.sh look    says how things are and changes nothing
#   hyprglass.sh login   the same, and loads it when Hyprland has only just started
#   hyprglass.sh up      loads it now, also after a crash: a person asked for it
#
# Each says one line for each step, and ends with one of these:
#   ready ours | ready own     it is loaded, by this script or by the person's config
#   waiting                    it can be loaded
#   missing                    hyprpm has none
#   problem version | failed | crashed | hyprland | paused <why> | load <why>
#
# A copy is loaded, not hyprpm's own file: "hyprpm update" may write over that
# one while Hyprland runs its code. Loading it makes Hyprland read its config
# again, so it only happens at a login or when a person asks.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
name=hyprglass
# shellcheck source=plugins/guard.sh
. "$here/../guard.sh"

# What Hyprland says about the plugin, or nothing while it is not loaded. A
# HyprGlass that does not fit stays in the list and says why it does nothing.
about() {
    ask plugin list | awk '/^Plugin / { on = $2 == "hyprglass" } on && /Description:/ { sub(/^[^:]*: */, ""); print; exit }'
}

# How it is, once it is in Hyprland.
ready() {
    case "$1" in
        Paused*) problem paused "$(printf '%s\n' "$1" | sed 's/^Paused ([a-z_]*): *//')" ;;
    esac
    if [ "$(cat "$state/loaded" 2>/dev/null)" = "$session" ]; then echo "ready ours"; else echo "ready own"; fi
}

# The file that hyprpm built for the Hyprland that runs.
find_built() {
    built=
    folder=${DYNOSHELL_HYPRPM:-/var/cache/hyprpm/$(id -un)}
    for one in "$folder"/*/hyprglass.so; do
        [ -s "$one" ] && [ -r "$one" ] && { built=$one; break; }
    done
    if [ -z "$built" ]; then
        for one in "$folder"/*/state.toml; do
            [ -r "$one" ] && awk '/^\[/ { on = $0 == "[hyprglass]" } on && /^failed *= *true/ { found = 1 } END { exit !found }' "$one" && problem failed
        done
        echo missing
        exit 0
    fi

    abi=$(ask version -j | value abiHash)
    [ -n "$abi" ] || problem hyprland
    # hyprpm notes what it built its plugins for.
    for_abi=$(sed -n "s/^hash *= *['\"]\([^'\"]*\)['\"].*/\1/p" "$folder/state.toml" 2>/dev/null | head -n 1)
    [ -z "$for_abi" ] || [ "$for_abi" = "$abi" ] || problem version
}

# Hyprland's own name for a session holds the second it started in.
just_started() {
    began=$(printf '%s' "$session" | cut -d_ -f2)
    case "$began" in ''|*[!0-9]*) return 1 ;; esac
    [ $(($(date +%s) - began)) -lt "${DYNOSHELL_LOGIN_SECONDS:-180}" ]
}

load() {
    dir=$state/$(printf '%s' "$abi" | tr -c 'A-Za-z0-9._-' '_')
    mkdir -p "$dir" || problem load "cannot write to $state"
    # In one step and as a new file: a copy that is loaded is never written to.
    cmp -s "$built" "$dir/hyprglass.so" || { cp "$built" "$dir/.new" && mv -f "$dir/.new" "$dir/hyprglass.so"; } || problem load "cannot write to $dir"

    echo loading
    mark_loading
    # hyprctl fails when Hyprland did not answer, at a busy login say: that is no refusal.
    for _ in 1 2 3; do
        said=$(hyprctl plugin load "$dir/hyprglass.so" 2>&1)
        answered=$?
        now=$(about)
        [ -z "$now" ] || break
        [ $answered -ne 0 ] || break
    done
    if [ -z "$now" ]; then
        rm -f "$state/trying"
        problem load "$(printf '%s' "$said" | tr '\n' ' ')"
    fi
    case "$now" in Paused*) rm -f "$state/trying" ;; esac
    ready "$now"

    drop_others "$dir"
    settled about
}

how=${1:-}
case "$how" in look|login|up) ;; *) echo "usage: hyprglass.sh look | login | up" >&2; exit 2 ;; esac

now=$(about)
if [ -n "$now" ]; then
    ready "$now"
    [ "$how" = look ] || settled about
    exit 0
fi

find_built
if [ "$how" = up ]; then
    forget_crash
elif crashed; then
    problem crashed
fi

if [ "$how" = up ] || { [ "$how" = login ] && just_started; }; then
    load
else
    echo waiting
fi
