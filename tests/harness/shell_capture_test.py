#!/usr/bin/env python3
"""Drives the screenshot and recording bar of the REAL shell.qml (tests/harness/stubs). usage: shell_capture_test.py [--python PY]

What this proves: opening and closing, drawing, moving and resizing the selection, the keys, the options that
are stored, which file and which recorder a choice leads to, the timer, the thumbnail, trimming, and the end
of a recording when its window closes.

It does not prove that a real picture or video is right; docs/TESTING.md says how that is tried."""
from __future__ import annotations

import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shell_start_test import run_once  # noqa: E402

# Every check in ShellCapture.qml.tmpl; one that silently stops reporting fails the test.
EXPECTED_CHECKS = 42


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    return run_once(args.python, "1", "ShellCapture.qml.tmpl", EXPECTED_CHECKS, "shell-capture")


if __name__ == "__main__":
    sys.exit(main())
