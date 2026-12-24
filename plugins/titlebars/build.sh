#!/bin/sh
# Builds the title bars for the Hyprland that is installed here.
#   build.sh <folder for the result>
# Needs g++ (15 or newer reads Hyprland's headers), pkg-config and the headers
# that come with the hyprland package. Exit codes DynoShell tells apart:
#   3 no compiler, 4 no Hyprland headers, 5 a Hyprland version it does not know.
set -eu

here=$(cd -- "$(dirname -- "$0")" && pwd)
out=${1:?usage: build.sh <folder>}
cxx=${CXX:-g++}

command -v "$cxx" >/dev/null 2>&1 && command -v pkg-config >/dev/null 2>&1 || { echo "g++ or pkg-config is missing" >&2; exit 3; }
pkg-config --exists hyprland pangocairo libdrm pixman-1 || { echo "the Hyprland headers are missing" >&2; exit 4; }

version=$(pkg-config --modversion hyprland)
case "$version" in
    0.55*) hypr=55 ;;
    0.56*) hypr=56 ;;
    0.57*) hypr=57 ;;
    *) echo "Hyprland $version is not supported" >&2; exit 5 ;;
esac

mkdir -p "$out"
work=$(mktemp -d "$out/.build.XXXXXX")
trap 'rm -rf "$work"' EXIT INT TERM

release=$(cat "$here/VERSION")
flags="-std=c++26 -O2 -fPIC -Wall -Wno-narrowing -DDYNO_HYPR=$hypr -DDYNO_VERSION=\"$release\" $(pkg-config --cflags hyprland pangocairo libdrm pixman-1)"

for part in options paint titlebars; do
    # shellcheck disable=SC2086  # the flags are several words
    "$cxx" $flags -c "$here/$part.cpp" -o "$work/$part.o" &
done
# `wait` alone always succeeds, so look at what was made.
wait
for part in options paint titlebars; do
    [ -s "$work/$part.o" ] || { echo "could not build $part" >&2; exit 1; }
done
# shellcheck disable=SC2046
"$cxx" -shared -o "$work/titlebars.so" "$work/options.o" "$work/paint.o" "$work/titlebars.o" $(pkg-config --libs pangocairo)
mv -f "$work/titlebars.so" "$out/titlebars.so"
echo "$out/titlebars.so"
