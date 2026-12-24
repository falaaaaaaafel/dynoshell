#!/bin/sh
# Apps that draw their own title bar (GNOME and other GTK apps) get their
# buttons where DynoShell's title bars have them, and in the same colours.
#   gtk.sh on <button layout> <css>
#   gtk.sh off
#
# What was there before is kept in DynoShell's state folder and comes back with
# `off`. The colours are in a file of their own; gtk.css only gets one line that
# reads it, so nothing a person or a theme wrote there is changed.
set -u

state=${XDG_STATE_HOME:-$HOME/.local/state}/dynoshell/gtk
config=${XDG_CONFIG_HOME:-$HOME/.config}
schema=org.gnome.desktop.wm.preferences
own=dynoshell-titlebar.css
line="@import url(\"$own\"); /* DynoShell title bars */"

# Written beside it first, so that an app never reads half a file.
put() { printf '%s\n' "$2" > "$1.dynoshell-new" && mv -f "$1.dynoshell-new" "$1"; }

layout() { gsettings get $schema button-layout 2>/dev/null | sed "s/^'//; s/'\$//"; }

buttons_on() {
    now=$(layout) || return 0
    [ -n "$now" ] || return 0
    [ "$now" = "$1" ] && return 0
    # Ours from before (another side was chosen) is not what the person had.
    if [ ! -f "$state/layout" ] || [ "$now" != "$(cat "$state/layout-ours" 2>/dev/null)" ]; then
        put "$state/layout" "$now"
    fi
    put "$state/layout-ours" "$1"
    gsettings set $schema button-layout "$1" 2>/dev/null
}

buttons_off() {
    [ -f "$state/layout" ] || return 0
    # Changed by someone since: then that is what they want.
    if [ "$(layout)" = "$(cat "$state/layout-ours" 2>/dev/null)" ]; then
        gsettings set $schema button-layout "$(cat "$state/layout")" 2>/dev/null
    fi
    rm -f "$state/layout" "$state/layout-ours"
}

colours_on() {
    for gtk in gtk-3.0 gtk-4.0; do
        folder=$config/$gtk
        file=$folder/gtk.css
        mkdir -p "$folder" 2>/dev/null || continue
        [ -w "$folder" ] || continue
        put "$folder/$own" "$1"

        # A link to a theme's file: read that file instead of writing into it.
        if [ -L "$file" ]; then
            link=$(readlink "$file")
            whole=$(readlink -f "$file")
            put "$state/$gtk-link" "$link"
            rm -f "$file"
            put "$file" "$line
@import url(\"file://$whole\");"
        elif [ ! -e "$file" ]; then
            put "$file" "$line"
        elif ! grep -qF "$own" "$file"; then
            # Imports have to come first.
            { printf '%s\n' "$line"; cat "$file"; } > "$file.dynoshell-new" && mv -f "$file.dynoshell-new" "$file"
        fi
    done
}

colours_off() {
    for gtk in gtk-3.0 gtk-4.0; do
        file=$config/$gtk/gtk.css
        if [ -f "$file" ] && [ ! -L "$file" ] && grep -qF "$own" "$file"; then
            if [ -f "$state/$gtk-link" ]; then
                rm -f "$file"
                ln -s "$(cat "$state/$gtk-link")" "$file"
            else
                # `grep` finds nothing when that line was all there was.
                grep -vF "$own" "$file" > "$file.dynoshell-new"
                if [ -s "$file.dynoshell-new" ]; then
                    mv -f "$file.dynoshell-new" "$file"
                else
                    rm -f "$file.dynoshell-new" "$file"
                fi
            fi
        fi
        rm -f "$state/$gtk-link" "$config/$gtk/$own"
    done
}

case "${1:-}" in
    on)
        mkdir -p "$state" || exit 1
        buttons_on "${2:?usage: gtk.sh on <button layout> <css>}"
        colours_on "${3:-}"
        ;;
    off)
        [ -d "$state" ] || exit 0
        buttons_off
        colours_off
        rmdir "$state" 2>/dev/null
        ;;
    *)
        echo "usage: gtk.sh on <button layout> <css> | off" >&2
        exit 2
        ;;
esac
exit 0
