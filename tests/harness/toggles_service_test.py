#!/usr/bin/env python3
"""Runs the real QuickToggleManager (DND schedule, Caffeine auto-stop) against a
fake system (stubs/Quickshell/Io). usage: toggles_service_test.py [--python PY]"""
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


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="toggles-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "TogglesService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=120)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings = {}, []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif line.startswith(("W|", "C|", "E|", "F|")):
            warnings.append(line)

    problems = []

    def expect(step, **fields):
        record = steps.get(step)
        if record is None:
            problems.append(f"step '{step}' missing")
            return
        for key, want in fields.items():
            if record[key] != want:
                problems.append(f"{step}: {key} = {record[key]!r}, expected {want!r}")

    expect("disabled-does-nothing", toggles=0, dndOn=False)
    expect("window-opens-turns-dnd-on", toggles=1)
    expect("settle-after-on", dndOn=True, dndEnabled=True, toggles=1, engaged=True)
    expect("window-closes-turns-dnd-off", toggles=2)
    expect("settle-after-off", dndOn=False, dndEnabled=False, toggles=2, engaged=False)
    expect("window-opens-with-manual-dnd", dndOn=True, toggles=2, engaged=False)
    expect("window-closes-keeps-manual-dnd", dndOn=True, toggles=2)
    expect("invalid-times-do-nothing", dndOn=False, toggles=2)
    expect("schedule-disabled-again", toggles=2)
    expect("caffeine-no-auto-stop", caffeine=True, timerRunning=False)
    expect("caffeine-manual-off", caffeine=False, timerRunning=False)
    expect("caffeine-auto-stop-armed", caffeine=True, timerRunning=True, timerInterval=30 * 60 * 1000)
    expect("caffeine-auto-stop-fires", caffeine=False)
    expect("caffeine-manual-off-cancels-timer", caffeine=True, timerRunning=True)
    expect("caffeine-manual-off-done", caffeine=False, timerRunning=False)

    if len(steps) != 16:
        problems.append(f"only {len(steps)}/16 steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} toggles-service: {len(steps)}/16 steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
