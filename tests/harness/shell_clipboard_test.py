#!/usr/bin/env python3
"""Drives the clipboard history of the REAL shell.qml (tests/harness/stubs). usage: shell_clipboard_test.py [--python PY]

What this proves: an item can be copied again and again although its id changes each time; an item
or files that are gone never empty the clipboard; the row under the pointer stays when the list is
read again; the arrow keys, Enter and Shift; what is pasted where, and with which keys; a long list.

It does not prove that a real app takes the paste."""
from __future__ import annotations

import argparse
import os
import subprocess
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from shell_start_test import run_once  # noqa: E402

# Every check in ShellClipboard.qml.tmpl; one that silently stops reporting fails the test.
EXPECTED_CHECKS = 27


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    return run_once(args.python, "1", "ShellClipboard.qml.tmpl", EXPECTED_CHECKS, "shell-clipboard")


if __name__ == "__main__":
    sys.exit(main())
