#!/usr/bin/env python3
"""Runs the real SystemLevelsManager (volume, brightness, DDC/CI external
monitors) against a fake system (stubs/Quickshell/Io). usage: levels_service_test.py [--python PY]"""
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
TOTAL = 13


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    work = Path(tempfile.mkdtemp(prefix="levels-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text((HERE / "LevelsService.qml.tmpl").read_text())
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "60"],
            capture_output=True, text=True, timeout=120)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    steps, warnings, refused = {}, [], []
    for line in proc.stdout.splitlines():
        if "RESULT " in line:
            record = json.loads(line.split("RESULT ", 1)[1])
            steps[record["label"]] = record
        elif "REFUSED " in line:
            refused.append(line.split("REFUSED ", 1)[1].strip())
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

    expect("laptop-with-monitor-discovered", available=True, internal=True, externals=2, brightness=50, volume=45)
    # One value reaches the panel and both monitors (255-step monitor is scaled).
    expect("one-slider-sets-every-screen", panel=70, monitor6=70, monitor9=179, panelSets=1, ddcSets=1)
    # Bursts coalesce: first value runs, the newest follows, the middle one is dropped.
    expect("burst-held", panelSets=2, ddcSets=2, panel=70)
    expect("burst-released", panel=30, monitor6=30, panelSets=3, ddcSets=3, brightness=30)
    expect("below-minimum-is-clamped", panel=5, monitor6=5, brightness=5)
    expect("volume-burst-held", volumeSets=1, volume=60)
    expect("volume-burst-released", volumeSets=2, wpctlVolume=60, volume=60)
    expect("desktop-monitors-only", available=True, internal=False, externals=1, brightness=35)
    expect("desktop-set", panelSets=0, ddcSets=1, monitor6=80)
    expect("laptop-without-ddcutil", available=True, externals=0, brightness=5)
    expect("laptop-set", panel=65, panelSets=1, ddcSets=0)
    expect("nothing-controllable", available=False, internal=False, externals=0)
    expect("nothing-set-refused", panelSets=0, ddcSets=0)
    if refused != ["false"]:
        problems.append(f"setBrightness with nothing controllable returned {refused!r}, expected ['false']")

    if len(steps) != TOTAL:
        problems.append(f"only {len(steps)}/{TOTAL} steps reported")
    problems += [f"qt warning: {w[:160]}" for w in warnings]

    print(f"{'FAIL' if problems else 'ok  '} levels-service: {len(steps)}/{TOTAL} steps")
    for problem in problems:
        print("       -", problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
