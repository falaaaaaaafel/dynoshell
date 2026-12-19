#!/usr/bin/env python3
"""Drives the real Settings > Keybindings page and manager with real clicks and key presses.
usage: keybindings_page_test.py [--python PY]

What this proves: a field always shows the stored shortcut (after typing, after a captured key,
after Clear, Clear all and Use suggested); a captured key ends the capture; refused shortcuts
(clash, Shift only, invalid text) leave the old text and say why; Escape cancels; a failing
Hyprland shows Try again. It does not prove that a real compositor delivers the keys (Hyprland
handles keys that it has bound before any client sees them)."""
from __future__ import annotations

import argparse
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROJECT = HERE.parents[1]
STEPS = 18


def preference_lines() -> str:
    shell = (PROJECT / "shell.qml").read_text()
    block = shell[shell.index("JsonAdapter {"):]
    props = re.findall(r'^\s*property\s+(bool|int|real|string)\s+(\w+)\s*:\s*(.+?)\s*$', block, re.M)
    return "\n".join(f"        property {kind} {name}: {default}" for kind, name, default in props)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    parser.add_argument("--verbose", action="store_true", help="print everything the runner printed")
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="keybindings-page-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        subprocess.run([sys.executable, "-I", str(HERE / "gen_mocks.py"), str(PROJECT), str(work / "mocks")],
                       check=True, stdout=subprocess.DEVNULL)
        template = (HERE / "KeybindingsPage.qml.tmpl").read_text()
        (work / "Test.qml").write_text(template.replace("PREFS_PROPS", preference_lines()))
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "90"],
            capture_output=True, text=True, timeout=180)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    if args.verbose:
        print(proc.stdout.replace("RESULT ", "\nRESULT "), proc.stderr, sep="\n")

    steps, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []

    def get(name):
        record = steps.get(name)
        if record is None:
            problems.append(f"step '{name}' missing")
        return record

    def field(name, action, want, stored=True):
        r = get(name)
        if not r:
            return None
        if r["fields"].get(action) != want:
            problems.append(f"{name}: field '{action}' shows {r['fields'].get(action)!r}, expected {want!r}")
        if stored:
            have = r["stored"].get(action, "")
            if have != want:
                problems.append(f"{name}: stored '{action}' is {have!r}, expected {want!r}")
        return r

    def all_empty(name):
        r = get(name)
        if r:
            for action, text in r["fields"].items():
                if text != "":
                    problems.append(f"{name}: field '{action}' still shows {text!r}")
            if r["stored"]:
                problems.append(f"{name}: shortcuts are still stored: {r['stored']}")

    all_empty("starts-empty")
    r = field("typed-shortcut", "dnd", "SUPER+N")
    if r and r["isError"]:
        problems.append(f"typed-shortcut: error {r['status']!r}")

    r = field("captured-shortcut", "caffeine", "SUPER+M")
    if r and r["focusedId"] != "":
        problems.append(f"captured-shortcut: the capture did not end (focus on {r['focusedId']})")

    field("clear-button-empties-the-field", "caffeine", "")
    field("captured-again", "caffeine", "SUPER+M")

    r = get("clear-all-empties-every-field")
    if r:
        for action, text in r["fields"].items():
            if text != "":
                problems.append(f"clear-all: field '{action}' still shows {text!r}")

    r = get("use-suggested-fills-the-fields")
    if r:
        want = {"spotlight": "SUPER+space", "control-centre": "SUPER+C", "dashboard": "SUPER+D", "input": "SUPER+period"}
        for action, text in r["fields"].items():
            if text != want.get(action, ""):
                problems.append(f"use-suggested: field '{action}' shows {text!r}, expected {want.get(action, '')!r}")

    r = field("clash-capture-reverts", "spotlight", "SUPER+space")
    if r and not (r["isError"] and "already used" in r["status"]):
        problems.append(f"clash-capture: status {r['status']!r}")
    if r and r["focusedId"] != "":
        problems.append("clash-capture: the field kept focus")

    r = get("capital-letter-is-typing")
    if r:
        if r["focusedId"] != "calendar" or r["fields"]["calendar"] not in ("A", "a") or r["stored"].get("calendar"):
            problems.append(f"capital-letter: focus={r['focusedId']!r} field={r['fields']['calendar']!r} stored={r['stored'].get('calendar')!r}; "
                            "Shift+letter must be typed into the field, not captured")
    field("capital-letter-cancelled", "calendar", "")
    r = field("shift-only-is-refused", "calendar", "")
    if r and not (r["isError"] and "SUPER, CTRL or ALT" in r["status"]):
        problems.append(f"shift-only: status {r['status']!r}")

    field("shifted-digit-is-captured", "calendar", "SUPER+SHIFT+1")

    r = field("escape-cancels-typing", "weather", "")
    r = field("invalid-text-reverts", "weather", "")
    if r and not r["isError"]:
        problems.append("invalid-text: no error was reported")

    r = get("focused-field-follows-clear")
    if r and r["focusedId"] != "calendar":
        problems.append(f"focused-field-follows-clear: focus is on {r['focusedId']!r}, expected the calendar field")
    field("focused-field-follows-clear", "calendar", "SUPER+SHIFT+1")
    field("focused-field-cleared", "calendar", "")

    r = get("failure-shows-try-again")
    if r and not (r["retryVisible"] and r["isError"] and "boom" in r["status"]):
        problems.append(f"failure: retryVisible={r['retryVisible']} status={r['status']!r}")
    r = get("try-again-recovers")
    if r and (r["retryVisible"] or r["isError"]):
        problems.append(f"try-again: retryVisible={r['retryVisible']} status={r['status']!r}")

    if len(steps) != STEPS:
        problems.append(f"{len(steps)}/{STEPS} steps reported")
    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:200]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" keybindings-page: {len(steps)}/{STEPS} steps")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
