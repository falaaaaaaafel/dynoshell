#!/usr/bin/env bash
# Runs every automated check and prints a pass / fail / skipped summary.
#
#   scripts/run-tests.sh            skipped checks are reported, exit 0 if nothing failed
#   scripts/run-tests.sh --strict   a skipped check is a failure (CI and release gate)
#
# The harness checks need PySide6 (set QTPY to a Python that has it).
set -uo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 1

STRICT=0
for arg in "$@"; do
    case "$arg" in
        --strict) STRICT=1 ;;
        -h|--help) sed -n '2,8p' "${BASH_SOURCE[0]}"; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; exit 2 ;;
    esac
done

PASSED=0
FAILED=0
SKIPPED=0
FAILURES=()
SKIPS=()

# run <label> <command...>: output is shown; a line starting with SKIPPED marks a skip.
run() {
    local label="$1"
    shift
    local out status

    out="$("$@" 2>&1)"
    status=$?
    printf '%s\n' "$out"

    if [ "$status" -ne 0 ]; then
        FAILED=$((FAILED + 1))
        FAILURES+=("$label")
    elif printf '%s\n' "$out" | grep -q '^SKIPPED'; then
        SKIPPED=$((SKIPPED + 1))
        SKIPS+=("$label")
    else
        PASSED=$((PASSED + 1))
    fi
}

QTPY="${QTPY:-python3}"

run "static validator" python3 -I scripts/validate-static.py

for test in tests/unit/*.test.cjs; do
    run "unit: $(basename "$test" .test.cjs)" node "$test"
done

run "title bars: build, load and the settings of GTK apps (temporary home)" python3 -I tests/harness/titlebars_script_test.py
run "Hyprland config: take over, keep, go back (temporary home)" python3 -I tests/harness/hyprland_config_script_test.py
run "updater: check, verify, install, go back (temporary home)" python3 -I tests/harness/updater_test.py

if "$QTPY" -c 'import PySide6' >/dev/null 2>&1; then
    run "harness: popup scenarios" python3 -I tests/harness/run.py --python "$QTPY"

    for service in weather toggles levels config notification keybindings power connectivity input_options input_layouts language network_details lock_screen privacy workspace audio_devices display wallpaper date_time power_automation update reminder sound alarm title_bar hyprland_config media; do
        run "service: $service" python3 -I "tests/harness/${service}_service_test.py" --python "$QTPY"
    done

    run "canvas: media accent" python3 -I tests/harness/media_accent_test.py --python "$QTPY"
    run "battery icon: fill on artwork colours" python3 -I tests/harness/battery_icon_test.py --python "$QTPY"
    run "wifi password: Enter connects" python3 -I tests/harness/wifi_password_test.py --python "$QTPY"
    run "command service: a command can be stopped" python3 -I tests/harness/command_service_test.py --python "$QTPY"
    run "render: icon tint exact (OpenGL)" python3 -I tests/harness/icon_tint_test.py --python "$QTPY"
    run "icons: on/off swap fades once" python3 -I tests/harness/swap_icon_test.py --python "$QTPY"
    run "service: volume and brightness HUD" python3 -I tests/harness/idle_hud_test.py --python "$QTPY"
    run "service: popup input grab" python3 -I tests/harness/popup_grab_test.py --python "$QTPY"
    run "popup: notification list and edge mask" python3 -I tests/harness/notification_list_test.py --python "$QTPY"
    run "settings: window and pages" python3 -I tests/harness/settings_window_test.py --python "$QTPY"
    run "settings: keybindings page" python3 -I tests/harness/keybindings_page_test.py --python "$QTPY"
    run "control centre: media card" python3 -I tests/harness/media_card_test.py --python "$QTPY"
    run "weather: popup" python3 -I tests/harness/weather_popup_test.py --python "$QTPY"
    run "calendar: reminders and world clocks" python3 -I tests/harness/calendar_popup_test.py --python "$QTPY"
    run "shell: starts and runs (real shell.qml)" python3 -I tests/harness/shell_start_test.py --python "$QTPY"
    run "shell: a start with stored settings (real shell.qml)" python3 -I tests/harness/shell_preferences_test.py --python "$QTPY"
    run "shell: popups, keys, the lock and a low screen (real shell.qml)" python3 -I tests/harness/shell_popups_test.py --python "$QTPY"
    run "shell: windows, their menu and the Settings window (real shell.qml)" python3 -I tests/harness/shell_windows_test.py --python "$QTPY"
    run "shell: every popup control clicked (real shell.qml)" python3 -I tests/harness/popup_click_tour_test.py --python "$QTPY"
    run "lint: own component members" python3 -I tests/harness/own_types_lint_test.py --python "$QTPY"
else
    SKIPPED=$((SKIPPED + 25))
    SKIPS+=("harness and service tests (PySide6 not available; set QTPY)")
    echo "SKIPPED: PySide6 not available - 25 harness checks did not run."
fi

for script in scripts/*.sh; do
    run "syntax: $script" bash -n "$script"
done

if command -v shellcheck >/dev/null 2>&1; then
    run "shellcheck" shellcheck -x scripts/*.sh
else
    SKIPPED=$((SKIPPED + 1))
    SKIPS+=("shellcheck (not installed)")
    echo "SKIPPED: shellcheck is not installed."
fi

if [ -x tests/install-test.sh ]; then
    run "installer sandbox" bash tests/install-test.sh
fi

run "bug report: nothing private in it" bash tests/bug-report-test.sh

echo
echo "=== Summary: $PASSED passed, $FAILED failed, $SKIPPED skipped ==="

if [ "$FAILED" -gt 0 ]; then
    printf 'FAILED: %s\n' "${FAILURES[@]}"
    exit 1
fi

if [ "$SKIPPED" -gt 0 ]; then
    printf 'SKIPPED: %s\n' "${SKIPS[@]}"

    if [ "$STRICT" -eq 1 ]; then
        echo "Strict mode: skipped checks count as failures." >&2
        exit 1
    fi

    echo "Not everything ran. Use --strict (CI and releases) to make skips fail."
else
    echo "All checks ran and passed."
fi

echo "QML runtime, qmllint and compositor checks must be run on the target system (see docs/TESTING.md)."
