#!/usr/bin/env python3
"""Loads the real SettingsWindow with stand-in services and opens every page.
usage: settings_window_test.py [--python PY] [--dump FILE | --compare FILE]

What this proves: every page named in SettingsCatalog.js loads without Qt warnings and shows
content, the sidebar and the catalogue agree, and (with --compare) a refactor left the pages
exactly as they were (same texts, titles and heights, in the same order). It does not prove how
a page looks (see the rendered screenshots) or that a control changes the right preference."""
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

# Until the catalogue exists, the pages are the ones the window had.
LEGACY_IDS = ["general", "appearance", "idle", "animation", "popups", "shadow", "keybindings", "config", "about"]


def preference_lines() -> str:
    shell = (PROJECT / "shell.qml").read_text()
    block = shell[shell.index("JsonAdapter {"):]
    props = re.findall(r'^\s*property\s+(bool|int|real|string)\s+(\w+)\s*:\s*(.+?)\s*$', block, re.M)
    return "\n".join(f"        property {kind} {name}: {default}" for kind, name, default in props)


def page_ids() -> list[str]:
    catalog = PROJECT / "components/settings/SettingsCatalog.js"
    if not catalog.exists():
        return LEGACY_IDS
    node = subprocess.run(
        ["node", "-e", "const l=require('./tests/unit/_load.cjs');const m=l('components/settings/SettingsCatalog.js');"
         "console.log(JSON.stringify(m.pageIds()))"], cwd=PROJECT, capture_output=True, text=True, check=True)
    return json.loads(node.stdout)


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    parser.add_argument("--dump", help="write what every page contains to FILE")
    parser.add_argument("--compare", help="fail unless every page contains exactly what FILE holds")
    parser.add_argument("--ids", help="comma separated page ids (default: all)")
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0

    ids = args.ids.split(",") if args.ids else page_ids()
    work = Path(tempfile.mkdtemp(prefix="settings-window-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        subprocess.run([sys.executable, "-I", str(HERE / "gen_mocks.py"), str(PROJECT), str(work / "mocks")],
                       check=True, stdout=subprocess.DEVNULL)
        template = (HERE / "SettingsWindow.qml.tmpl").read_text()
        qml = template.replace("PREFS_PROPS", preference_lines()).replace("PAGE_IDS", json.dumps(ids))
        (work / "Test.qml").write_text(qml)
        proc = subprocess.run(
            [args.python, str(HERE / "qt_runner.py"), str(HERE / "stubs"), str(work / "Test.qml"), "120"],
            capture_output=True, text=True, timeout=240)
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
    for page in ids:
        record = steps.get(page)
        if record is None:
            problems.append(f"page '{page}' was not reported")
        elif not record["loaded"] or record["height"] <= 0 or len(record["items"]) < 3:
            problems.append(f"page '{page}' did not load or is empty (height {record['height']}, {len(record['items'])} items)")

    if args.dump:
        Path(args.dump).write_text(json.dumps(steps, indent=1, sort_keys=True))
    if args.compare:
        before = json.loads(Path(args.compare).read_text())
        for page, old in before.items():
            new = steps.get(page)
            if new is None:
                problems.append(f"compare: page '{page}' is gone")
            elif new["items"][1:] != old["items"][1:] or new["height"] != old["height"] \
                    or len(new["items"]) != len(old["items"]):
                # Item 0 is the page's own type name, which a file split legitimately changes.
                changed = next((i for i, (a, b) in enumerate(zip(old["items"], new["items"])) if i > 0 and a != b), None)
                where = f" first difference at item {changed}: {old['items'][changed]!r} -> {new['items'][changed]!r}" if changed is not None else ""
                problems.append(f"compare: page '{page}' differs (height {old['height']} -> {new['height']}, "
                                f"{len(old['items'])} -> {len(new['items'])} items);{where}")

    if proc.returncode != 0:
        problems.append(f"runner exited with {proc.returncode}: {proc.stderr.strip()[-300:]}")
    problems.extend(f"qt warning: {w[:220]}" for w in warnings)

    for problem in problems:
        print("  -", problem)
    print(("FAIL" if problems else "ok  ") + f" settings-window: {len(steps)}/{len(ids)} pages")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
