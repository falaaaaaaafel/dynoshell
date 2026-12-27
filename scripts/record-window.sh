#!/usr/bin/env bash
# Records a window, an area or a screen with gpu-screen-recorder.
#
#   record-window.sh TARGET OUTPUT SOUND CURSOR
#
#   TARGET  window:<address without 0x> | region:<screen>@x,y,w,h | screen:<screen>
#   SOUND   what gpu-screen-recorder calls it ("default_output|default_input"), or ""
#   CURSOR  yes | no
#
# gpu-screen-recorder can only follow a window through the desktop portal, which
# asks the person to pick a window, a second time. So this starts a portal of its
# own, on a D-Bus of its own, that answers with TARGET. The portal of the session,
# its settings and what other apps may record stay as they are, and everything
# here ends with the recording. SIGINT finishes the file.
set -uo pipefail

PORTAL_DIR="${DYNOSHELL_PORTAL_DIR:-/usr/lib}"

# The portal's question: which window (its list has every window's address).
if [ "${1:-}" = "--pick" ]; then
    case "$DYNOSHELL_RECORD_TARGET" in
        window:*) ;;
        *) printf '[SELECTION]/%s\n' "$DYNOSHELL_RECORD_TARGET"; exit 0 ;;
    esac
    list="${XDPH_WINDOW_SHARING_LIST:-}"
    while [[ "$list" == *"[HA>]"* ]]; do
        entry="${list%%"[HA>]"*}"
        list="${list#*"[HA>]"}"
        address="$(printf '%x' "${entry##*"[HE>]"}" 2>/dev/null)" || continue
        if [ "window:$address" = "$DYNOSHELL_RECORD_TARGET" ]; then
            printf '[SELECTION]/window:%s\n' "${entry%%"[HC>]"*}"
            exit 0
        fi
    done
    echo "The window is gone." >&2
    exit 1
fi

# On the D-Bus of its own: the two halves of the portal, then the recorder.
if [ "${1:-}" = "--inside" ]; then
    shift
    portals=()
    recorder=""
    stopping=0
    # shellcheck disable=SC2317,SC2329  # called by the trap
    stop() { stopping=1; [ -n "$recorder" ] && kill -INT "$recorder" 2>/dev/null; }
    trap stop INT TERM

    XDG_CONFIG_HOME="$DYNOSHELL_RECORD_DIR/config" "$PORTAL_DIR/xdg-desktop-portal-hyprland" >/dev/null 2>&1 &
    portals+=($!)
    XDG_CURRENT_DESKTOP=Hyprland "$PORTAL_DIR/xdg-desktop-portal" >/dev/null 2>&1 &
    portals+=($!)
    trap 'kill "${portals[@]}" 2>/dev/null' EXIT

    ready=0
    for _ in $(seq 60); do
        [ "$stopping" -eq 1 ] && exit 1
        if dbus-send --session --print-reply --dest=org.freedesktop.portal.Desktop /org/freedesktop/portal/desktop \
            org.freedesktop.DBus.Properties.Get string:org.freedesktop.portal.ScreenCast string:AvailableSourceTypes >/dev/null 2>&1; then
            ready=1
            break
        fi
        sleep 0.05
    done
    if [ "$ready" -eq 0 ]; then
        echo "The desktop portal did not start." >&2
        exit 1
    fi

    sound=()
    [ -n "$3" ] && sound=(-ac aac -a "$3")
    gpu-screen-recorder -w portal -restore-portal-session no -portal-session-token-filepath "$DYNOSHELL_RECORD_DIR/token" \
        -c mkv -k h264 -f 60 -fallback-cpu-encoding yes -cursor "$4" -v no "${sound[@]}" -o "$2" >&2 &
    recorder=$!
    [ "$stopping" -eq 1 ] && kill -INT "$recorder"
    while :; do
        wait "$recorder"
        status=$?
        kill -0 "$recorder" 2>/dev/null || break
    done
    exit "$status"
fi

if [ $# -ne 4 ]; then
    sed -n '2,8p' "${BASH_SOURCE[0]}" >&2
    exit 2
fi
if ! [[ "$1" =~ ^(window:[0-9a-f]+|screen:[A-Za-z0-9_.:-]+|region:[A-Za-z0-9_.:-]+@[0-9]+,[0-9]+,[0-9]+,[0-9]+)$ ]]; then
    echo "Not a target: $1" >&2
    exit 2
fi

self="$(realpath -- "${BASH_SOURCE[0]}")"
DYNOSHELL_RECORD_DIR="$(mktemp -d "${XDG_RUNTIME_DIR:-/tmp}/dynoshell-record.XXXXXX")" || exit 1
export DYNOSHELL_RECORD_DIR
export DYNOSHELL_RECORD_TARGET="$1"
inside=""
trap 'rm -rf -- "$DYNOSHELL_RECORD_DIR"' EXIT
# (TERM: what bash starts beside itself does not hear INT.)
trap '[ -n "$inside" ] && kill -TERM "$inside" 2>/dev/null' INT TERM

mkdir -p "$DYNOSHELL_RECORD_DIR/config/hypr"
printf '#!/usr/bin/env bash\nexec bash %q --pick\n' "$self" > "$DYNOSHELL_RECORD_DIR/pick"
chmod 700 "$DYNOSHELL_RECORD_DIR/pick"
printf 'screencopy {\n    max_fps = 60\n    custom_picker_binary = %s\n}\n' "$DYNOSHELL_RECORD_DIR/pick" > "$DYNOSHELL_RECORD_DIR/config/hypr/xdph.conf"
cat > "$DYNOSHELL_RECORD_DIR/bus.conf" <<EOF
<!DOCTYPE busconfig PUBLIC "-//freedesktop//DTD D-Bus Bus Configuration 1.0//EN" "http://www.freedesktop.org/standards/dbus/1.0/busconfig.dtd">
<busconfig>
  <type>session</type>
  <listen>unix:path=$DYNOSHELL_RECORD_DIR/bus</listen>
  <auth>EXTERNAL</auth>
  <policy context="default">
    <allow send_destination="*" eavesdrop="true"/>
    <allow eavesdrop="true"/>
    <allow own="*"/>
  </policy>
</busconfig>
EOF

# The bus as a child of its own: it then ends with this script, and the signal
# reaches the part that records.
dbus-daemon --config-file="$DYNOSHELL_RECORD_DIR/bus.conf" --nofork >/dev/null 2>&1 &
bus=$!
trap 'kill "$bus" 2>/dev/null; rm -rf -- "$DYNOSHELL_RECORD_DIR"' EXIT
for _ in $(seq 40); do
    [ -S "$DYNOSHELL_RECORD_DIR/bus" ] && break
    sleep 0.05
done

DBUS_SESSION_BUS_ADDRESS="unix:path=$DYNOSHELL_RECORD_DIR/bus" bash "$self" --inside "$@" &
inside=$!
while :; do
    wait "$inside"
    status=$?
    kill -0 "$inside" 2>/dev/null || break
done
exit "$status"
