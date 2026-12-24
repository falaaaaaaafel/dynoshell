#!/bin/sh
# Makes DynoShell the Hyprland config of this account, and puts the config from
# before back. Settings > Hyprland, the installer and the uninstaller use it.
#
#   status           what Hyprland loads now, as key=value lines
#   read             the config from before, for DynoShell to copy from
#   take [SECONDS]   Hyprland loads DynoShell's config from now on. With SECONDS
#                    the config from before comes back unless `keep` follows
#   keep             the answer to "Keep this?"
#   back             the config from before
#   refresh          writes DynoShell's part again (after an update)
#   release          another config took its place, and that is fine
#   request, unrequest   take it as soon as DynoShell runs (the installer)
#   imported         DynoShell has copied what `take` had read
#
# Hyprland reads ~/.config/hypr/hyprland.lua. That file gets a few lines that
# load ~/.config/dynoshell/hyprland.lua. The file from before goes to
# ~/.local/state/dynoshell/backups. A hyprland.conf stays where it is: Hyprland
# does not read it while there is a hyprland.lua.
set -u

here=$(cd -- "$(dirname -- "$0")" && pwd)
tree=$(dirname -- "$here")
config=${XDG_CONFIG_HOME:-$HOME/.config}
own=$config/dynoshell
folder=$config/hypr
main=$folder/hyprland.lua
state=${XDG_STATE_HOME:-$HOME/.local/state}/dynoshell
notes=$state/hyprland-config        # wanted, waiting, request, old
backups=$state/backups
line='dofile(DYNOSHELL_CONFIG .. "/hyprland.lua")'

say() { printf '%s\n' "$1"; }
fail() { printf '%s\n' "$1" >&2; exit 1; }

# A file is written next to its place and moved there, so Hyprland (which reads
# the file as soon as it changes) never sees half of it.
write() { # write <file>, the text on stdin
    write_tmp=$1.dynoshell.$$
    cat > "$write_tmp" && mv -f -- "$write_tmp" "$1"
}

# "text" as a Lua string.
lua_string() { printf '"%s"' "$(printf '%s' "$1" | sed 's/[\\"]/\\&/g')"; }

is_own() { [ -f "$main" ] && grep -Fq "$line" "$main" && ! grep -Eq '^[[:space:]]*--.*dofile\(DYNOSHELL_CONFIG' "$main"; }

# =================================
# THE RUNNING HYPRLAND
# =================================

eval_says() { [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && hyprctl eval "$1" 2>/dev/null; }

# lua, conf (a hyprland.conf, which cannot be exchanged while it runs) or none.
provider() {
    answer=$(eval_says 'local x = 1') || { say none; return; }
    case $answer in
        ok*) say lua ;;
        *'only supported with the lua'*) say conf ;;
        *) say none ;;
    esac
}

# "0.54.3" when this Hyprland is too old to read a Lua config, else nothing.
too_old() {
    found=
    [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || found=$(hyprctl version -j 2>/dev/null | sed -n 's/.*"\(version\|tag\)": *"v\{0,1\}\([0-9][0-9.]*\).*/\2/p' | head -n 1)
    [ -n "$found" ] || found=$(Hyprland --version 2>/dev/null | sed -n 's/^Hyprland v\{0,1\}\([0-9][0-9.]*\).*/\1/p' | head -n 1)
    printf '%s\n' "$found" | awk -F. '$1 != "" && $1 == 0 && $2 < 55 { printf "%s", $0 }'
}

# The config file someone started Hyprland with: it is read instead of ours.
explicit() {
    [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || return 0
    pid=$(head -n 1 "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypr/$HYPRLAND_INSTANCE_SIGNATURE/hyprland.lock" 2>/dev/null)
    case $pid in ''|*[!0-9]*) return 0 ;; esac
    proc=${DYNOSHELL_PROC:-/proc}/$pid
    given=$(tr '\0' '\n' < "$proc/cmdline" 2>/dev/null | sed -n '/^\(--config\|-c\)$/{n;p;q;}; s/^--config=//p' | head -n 1)
    [ -n "$given" ] || given=$(tr '\0' '\n' < "$proc/environ" 2>/dev/null | sed -n 's/^HYPRLAND_CONFIG=//p' | head -n 1)
    [ -z "$given" ] || [ "$(readlink -f -- "$given")" = "$(readlink -f -- "$main")" ] || printf '%s' "$given"
}

reload() {
    [ "$(provider)" = lua ] && hyprctl reload >/dev/null 2>&1
    return 0
}

# =================================
# STATUS
# =================================

# The program that asks for an administrator password: the first that is
# installed, in the order of config/hyprland.lua.
admin_window() {
    for d in /usr/lib /usr/libexec /usr/lib/*/libexec /run/current-system/sw/libexec; do
        for n in hyprpolkitagent/hyprpolkitagent hyprpolkitagent polkit-kde-authentication-agent-1 polkit-gnome/polkit-gnome-authentication-agent-1 polkit-gnome-authentication-agent-1 mate-polkit/polkit-mate-authentication-agent-1 polkit-mate-authentication-agent-1 xfce-polkit/xfce-polkit xfce-polkit; do
            [ -f "$d/$n" ] && [ -x "$d/$n" ] && { printf '%s' "$d/$n"; return; }
        done
    done
    command -v lxqt-policykit-agent || command -v lxpolkit || :
}

yes_no() { if "$@"; then printf yes; else printf no; fi; }
loaded() { case $(eval_says 'assert(DYNOSHELL_CONFIG)') in ok*) return 0 ;; esac; return 1; }

status() {
    say "main=$main"
    say "own=$(yes_no is_own)"
    say "wanted=$(yes_no test -f "$notes/wanted")"
    say "backup=$(cat "$notes/wanted" 2>/dev/null)"
    say "waiting=$(yes_no test -f "$notes/waiting")"
    say "request=$(yes_no test -f "$notes/request")"
    say "import=$(yes_no test -f "$notes/old")"
    say "provider=$(provider)"
    say "loaded=$(yes_no loaded)"
    say "explicit=$(explicit)"
    if [ -f "$main" ] || [ -L "$main" ]; then say "now=lua"
    elif [ -f "$folder/hyprland.conf" ]; then say "now=conf"
    else say "now=none"; fi
    say "custom=$own/custom.lua"
    say "admin=$(admin_window)"
    say "nvidia=$(yes_no test -e "${DYNOSHELL_PROC:-/proc}/driver/nvidia/version")"
    say "script=$here/hyprland-config.sh"
}

# =================================
# THE CONFIG FROM BEFORE
# =================================

seen=

# A path as a config writes it, seen from its folder.
absolute() { # absolute <path> <folder>
    # shellcheck disable=SC2016  # the config has these words in it
    printf '%s' "$1" | sed -e "s|^~/|$HOME/|" -e "s|^\${*HOME}*/|$HOME/|" -e "s|^\${*XDG_CONFIG_HOME}*/|$config/|" \
        -e "t" -e "/^\//!s|^|$2/|"
}

# One file, then the files it loads; none twice.
dump() { # dump <file>
    [ -f "$1" ] && [ -r "$1" ] || return 0
    case "$seen" in *"|$1|"*) return 0 ;; esac
    [ "$(printf '%s' "$seen" | tr -cd '|' | wc -c)" -lt 160 ] || return 0
    [ "$(wc -c < "$1")" -lt 400000 ] || return 0
    seen="$seen|$1|"

    printf '\n@@dynoshell file %s\n' "$1"
    cat -- "$1"

    case $1 in
        *.lua)
            # require("a.b"), require("/path/a.lua"), dofile("path"), pcall(dofile, "path"),
            # dofile(os.getenv("HOME") .. "/path")
            sed -n -e '/^[[:space:]]*--/d' -e 's/os\.getenv("HOME")[[:space:]]*\.\.[[:space:]]*"\//"~\//g' -e 's/^\([^"]*[^-"]\|\)\(require\|dofile\|loadfile\)[[:space:](,]*["'"'"']\([^"'"'"']*\)["'"'"'].*/\2 \3/p' "$1" ;;
        *)
            sed -n 's/^[[:space:]]*source[[:space:]]*=[[:space:]]*\([^#]*[^#[:space:]]\).*/source \1/p' "$1" ;;
    esac > "$list.$depth"

    depth=$((depth + 1))
    while read -r how what; do
        case $how in
            require)
                case $what in
                    */*) set -- "$(absolute "$what" "$folder")" ;;
                    *) set -- "$folder/$(printf '%s' "$what" | tr . /)" ;;
                esac
                for f in "$1" "$1.lua" "$1/init.lua"; do dump_kept "$f"; done ;;
            source)
                # The path may hold * and the like.
                for f in $(absolute "$what" "$folder"); do dump_kept "$f"; done ;;
            *) dump_kept "$(absolute "$what" "$folder")" ;;
        esac
    done < "$list.$((depth - 1))"
    depth=$((depth - 1))
}

# What DynoShell wrote itself is not from before.
dump_kept() { case $1 in "$own"/*) ;; *) dump "$1" ;; esac; }

ask() { # ask <name> <hyprctl arguments...>
    printf '\n@@dynoshell %s\n' "$1"
    shift
    hyprctl "$@" 2>/dev/null
}

read_old() {
    list=$(mktemp) || return 1
    depth=0
    printf '@@dynoshell home %s\n' "$HOME"
    given=$(explicit)
    if [ -n "$given" ]; then folder=$(dirname -- "$given"); dump "$given"
    elif is_own; then :
    elif [ -f "$main" ]; then dump "$main"
    else dump "$folder/hyprland.conf"; fi
    rm -f -- "$list" "$list".*

    if [ "$(provider)" != none ]; then
        ask monitors -j monitors all
        for o in kb_layout kb_variant kb_model kb_options kb_rules kb_file numlock_by_default repeat_rate repeat_delay; do
            ask "option $o" -j getoption "input:$o"
        done
    fi
    printf '\n@@dynoshell end\n'
}

# =================================
# TAKE AND GIVE BACK
# =================================

write_parts() {
    mkdir -p -- "$own" || return 1
    if ! cmp -s -- "$tree/config/hyprland.lua" "$own/hyprland.lua"; then
        write "$own/hyprland.lua" < "$tree/config/hyprland.lua" || return 1
    fi
    [ -e "$own/custom.lua" ] || write "$own/custom.lua" <<TEXT
-- Your own lines for Hyprland. DynoShell loads this file last and never writes
-- to it again. Hyprland reads it as soon as you save it.
-- What you can write: https://wiki.hypr.land/Configuring/Start/
--
-- hl.bind("SUPER + B", hl.dsp.exec_cmd("firefox"))
TEXT
}

start_command() {
    case $tree in
        "$config/quickshell/"*/*) printf 'qs -p "%s" --no-duplicate' "$tree" ;;
        "$config/quickshell/"*) printf 'qs -c %s --no-duplicate' "$(basename -- "$tree")" ;;
        *) printf 'qs -p "%s" --no-duplicate' "$tree" ;;
    esac
}

# Puts a copy of a config aside: hyprland.lua and hyprland.conf (a link as a link).
put_aside() {
    aside=$backups/hyprland-$(date +%Y%m%d-%H%M%S)-$$
    mkdir -p -- "$aside" || return 1
    for f in hyprland.lua hyprland.conf; do
        if [ -e "$folder/$f" ] || [ -L "$folder/$f" ]; then cp -pP -- "$folder/$f" "$aside/$f" || return 1; fi
    done
    printf '%s' "$aside"
}

# Stops with the reason when this Hyprland would not read it.
can_take() {
    given=$(explicit)
    [ -z "$given" ] || fail "Hyprland was started with its own config file ($given), so it does not read $main."
    old=$(too_old)
    [ -z "$old" ] || fail "This is Hyprland $old. DynoShell's config needs Hyprland 0.55 or newer."
}

take() {
    seconds=${1:-}
    case $seconds in *[!0-9]*) fail "Not a number of seconds: $seconds" ;; esac
    can_take
    mkdir -p -- "$notes" "$folder" || fail "Could not make $notes."
    rm -f -- "$notes/request"

    write_parts || fail "Could not write to $own."

    if is_own && [ -f "$notes/wanted" ]; then
        say "already"
        reload
        return 0
    fi

    # Ours, but no longer known here (the state folder was removed): nothing to put aside.
    if is_own; then
        backup=
    else
        # DynoShell copies from it when it runs for the first time, unless it does so now.
        rm -f -- "$notes/old"
        [ -n "$seconds" ] || [ "${DYNOSHELL_RUNS:-}" = 1 ] || read_old > "$notes/old"
        backup=$(put_aside) || fail "Could not copy the config from before to $backups."
    fi

    write "$main" <<TEXT || fail "Could not write $main."
-- DynoShell is the Hyprland config of this account (Settings > Hyprland).
--
-- Your own lines go into this file, which loads last and is never overwritten:
--   $own/custom.lua
-- The config from before is in:
--   ${backup:-(there was none)}
-- To go back to it: Settings > Hyprland, or
--   sh "$here/hyprland-config.sh" back
DYNOSHELL_CONFIG = $(lua_string "$own")
DYNOSHELL_START = $(lua_string "$(start_command)")
$line
TEXT
    printf '%s\n' "$backup" > "$notes/wanted"

    if [ -n "$seconds" ]; then
        token=$$-$(date +%s)
        printf '%s\n' "$token" > "$notes/waiting"
        # Beside DynoShell, which may be what does not work.
        setsid sh "$here/hyprland-config.sh" guard "$token" "$seconds" >/dev/null 2>&1 < /dev/null &
    fi

    say "taken"
    reload
}

guard() {
    sleep "$2"
    [ "$(cat "$notes/waiting" 2>/dev/null)" = "$1" ] && back
}

back() {
    rm -f -- "$notes/waiting" "$notes/request" "$notes/old"
    [ -f "$notes/wanted" ] || { say "not ours"; return 0; }
    backup=$(cat "$notes/wanted")

    # Another config has taken its place: that one stays.
    if [ -e "$main" ] && ! is_own; then
        rm -f -- "$notes/wanted"
        say "left alone"
        return 0
    fi

    if [ -n "$backup" ] && [ ! -d "$backup" ]; then
        fail "The config from before is gone: $backup"
    fi

    # Lines someone added to the few of DynoShell are not thrown away.
    if [ -e "$main" ] && [ "$(grep -cv '^--' "$main")" -gt 3 ]; then put_aside >/dev/null || fail "Could not copy $main to $backups."; fi

    if [ -n "$backup" ] && { [ -e "$backup/hyprland.lua" ] || [ -L "$backup/hyprland.lua" ]; }; then
        { cp -pP -- "$backup/hyprland.lua" "$main.dynoshell.$$" && mv -f -- "$main.dynoshell.$$" "$main"; } || fail "Could not write $main."
    else
        # There was none, or a hyprland.conf, which is still there.
        rm -f -- "$main"
    fi

    rm -f -- "$notes/wanted"
    say "back"
    reload
}

# =================================

command=${1:-}
[ $# -gt 0 ] && shift

case $command in
    status) status ;;
    read) read_old ;;
    take) take "$@" ;;
    keep) rm -f -- "$notes/waiting" ;;
    back) back ;;
    refresh) is_own && write_parts ;;
    release) rm -f -- "$notes/wanted" "$notes/waiting" ;;
    request) can_take; mkdir -p -- "$notes" && : > "$notes/request" ;;
    unrequest) rm -f -- "$notes/request" ;;
    old) cat -- "$notes/old" ;;
    imported) rm -f -- "$notes/old" ;;
    guard) guard "$@" ;;
    -h|--help|'') sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//' ;;
    *) fail "Unknown command: $command (see --help)" ;;
esac
