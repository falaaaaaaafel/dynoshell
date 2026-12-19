#!/usr/bin/env python3
"""Runs the real KeybindingsManager against a fake Hyprland and a fake FileView.
usage: keybindings_service_test.py [--python PY]

What this proves: shortcuts are bound exactly once (also when the shell learns them after
Hyprland already loaded keybinds.lua, after a reload, and when two actions swap keys); a failing
hyprctl stops the queue, is reported, and the next change re-applies everything (including
removals made while it was broken); a hyprctl that never answers is given up on and does not
block later changes; "Use suggested" keeps custom shortcuts. It does not prove what a real
Hyprland prints or does: the fake follows the documented reply ("ok" or the Lua error)."""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
STEPS = 17


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="keybindings-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "KeybindingsService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, order, warnings = {}, [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
            order.append(record["label"])
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []

    def get(name):
        record = steps.get(name)
        if record is None:
            problems.append(f"step '{name}' missing")
        return record

    def binds(name, want):
        r = get(name)
        if r and r["binds"] != want:
            problems.append(f"{name}: binds {r['binds']}, expected {want}")
        return r

    def prev_calls(name):
        index = order.index(name) if name in order else 0
        return steps[order[index - 1]]["calls"] if index > 0 else 0

    r = get("not-ready-sends-nothing")
    if r:
        if r["calls"] != 0 or r["binds"] != {} or r["writes"] != 0:
            problems.append(f"not-ready: calls={r['calls']} binds={r['binds']} writes={r['writes']}, expected nothing")
        if r["bindings"] != {"spotlight": "SUPER+space"}:
            problems.append(f"not-ready: the shortcut was not stored: {r['bindings']}")

    r = binds("ready-binds-once", {"SUPER + space": 1})
    if r and 'hl.bind("SUPER + space"' not in r["file"]:
        problems.append("ready: keybinds.lua was not written")

    binds("late-load-does-not-double-bind", {"SUPER + C": 1})      # old code left 2 binds
    binds("edit-moves-the-key", {"SUPER + SHIFT + C": 1})
    binds("swap-keeps-one-bind-each", {"SUPER + SHIFT + C": 1, "SUPER + N": 1, "SUPER + M": 1})
    r = binds("swapped", {"SUPER + SHIFT + C": 1, "SUPER + N": 1, "SUPER + M": 1})
    if r:
        if "toggles dnd" not in r["cmds"]["SUPER + M"][0] or "toggles caffeine" not in r["cmds"]["SUPER + N"][0]:
            problems.append(f"swapped: keys point at the wrong actions: {r['cmds']}")

    r = get("clash-refused")
    if r:
        if not r["isError"] or "already used" not in r["status"]:
            problems.append(f"clash-refused: status {r['status']!r}")
        if r["calls"] != prev_calls("clash-refused"):
            problems.append("clash-refused: a refused shortcut still reached hyprctl")

    r = get("failure-stops-and-remembers")
    if r:
        if not (r["isError"] and "boom" in r["status"] and r["needsResync"]):
            problems.append(f"failure: status {r['status']!r} isError={r['isError']} needsResync={r['needsResync']}")
        if r["queue"] != 0 or r["busy"]:
            problems.append("failure: the queue was not dropped")
        if r["calls"] != prev_calls("failure-stops-and-remembers") + 1:
            problems.append(f"failure: {r['calls'] - prev_calls('failure-stops-and-remembers')} hyprctl calls, expected 1")
        if r["bindings"].get("calendar") != "SUPER+K" or r["bindings"].get("weather") != "SUPER+W":
            problems.append("failure: the shortcuts were not saved")

    full = {"SUPER + SHIFT + C": 1, "SUPER + M": 1, "SUPER + N": 1, "SUPER + K": 1, "SUPER + W": 1, "SUPER + P": 1}
    r = binds("recovers-with-a-full-resync", full)
    if r and (r["needsResync"] or r["isError"] or r["status"] != "Shortcuts applied."):
        problems.append(f"recovers: status {r['status']!r} needsResync={r['needsResync']}")

    r = get("removal-while-broken-is-not-lost")
    if r and not (r["needsResync"] and "SUPER + P" in r["binds"]):
        problems.append("removal-while-broken: expected the failed unbind to leave SUPER+P bound and needsResync set")
    binds("clear-all-after-failure", {})        # the resync unbinds everything this session touched
    r = get("clear-all-after-failure")
    if r and r["needsResync"]:
        problems.append("clear-all-after-failure: still needs a resync")

    r = get("hang-is-given-up")
    if r:
        if not (r["isError"] and "did not answer" in r["status"] and r["needsResync"]):
            problems.append(f"hang: status {r['status']!r} needsResync={r['needsResync']}")
        if r["busy"] or r["queue"] != 0:
            problems.append("hang: the manager is still blocked by the call that never answered")
    binds("retry-after-hang", {"SUPER + space": 1})
    r = get("retry-after-hang")
    if r and (r["needsResync"] or r["isError"]):
        problems.append(f"retry-after-hang: status {r['status']!r}")

    binds("reload-rebinds-once", {"SUPER + space": 1})
    r = get("other-events-ignored")
    if r and r["calls"] != prev_calls("other-events-ignored"):
        problems.append("other-events: an unrelated Hyprland event caused hyprctl calls")
    binds("reload-while-a-call-is-running", {"SUPER + space": 1})

    r = binds("suggested-keeps-custom-shortcuts",
              {"SUPER + K": 1, "SUPER + space": 1, "SUPER + C": 1, "SUPER + D": 1, "SUPER + period": 1})
    if r:
        if r["bindings"].get("calendar") != "SUPER+K":
            problems.append(f"suggested: the custom Calendar shortcut was lost: {r['bindings']}")
        if r["status"] != "Suggested shortcuts applied.":
            problems.append(f"suggested: status {r['status']!r}")

    if len(steps) != STEPS:
        problems.append(f"{len(steps)}/{STEPS} steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:200]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" keybindings-service: {len(steps)}/{STEPS} steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
