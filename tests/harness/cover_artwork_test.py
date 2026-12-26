#!/usr/bin/env python3
"""Renders the real CoverArtwork with OpenGL (under Xvfb) and reads its pixels:
the cover must be drawn on the resting island, on the island under the pointer,
and again once the island has gone back to rest.

The island gives its cover smooth corners while it is large and plain round ones
at rest, so the shape that cuts the cover out changes from one kind to the other
and back. It once came back empty: after the first hover or popup the cover was
gone until the shell started again, with every property still saying "shown".
Only pixels tell, so nothing but a real renderer can check this.
usage: cover_artwork_test.py [--python PY]"""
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

COVER = (230, 40, 60)
BACKGROUND = (32, 32, 32)
SIZE = 48
MARGIN = 8
TOLERANCE = 3

# Name, smoothness and corner ratio of each step, in the order of a hover.
STEPS = (
    ("at rest", 0.0, 0.5),
    ("under the pointer", 0.6, 0.22),
    ("back at rest", 0.0, 0.5),
    ("under the pointer again", 0.6, 0.22),
    ("back at rest again", 0.0, 0.5),
)

RENDER = r"""
import json, sys
from PySide6.QtCore import QTimer, QUrl
from PySide6.QtGui import QColor, QGuiApplication, QImage
from PySide6.QtQuick import QQuickView
work, stubs, steps, cover = sys.argv[1], sys.argv[2], json.loads(sys.argv[3]), json.loads(sys.argv[4])
app = QGuiApplication([])
picture = QImage(64, 64, QImage.Format_RGB32)
picture.fill(QColor(*cover))
picture.save(f'{work}/cover.png')
view = QQuickView()
view.engine().addImportPath(stubs)
view.setSource(QUrl.fromLocalFile(f'{work}/Test.qml'))
if view.status() != QQuickView.Status.Ready:
    for e in view.errors():
        print('E|' + e.toString())
    sys.exit(3)
view.show()
root = view.rootObject()
def look(i):
    image = view.grabWindow()
    middle = image.pixelColor(image.width() // 2, image.height() // 2)
    corner = image.pixelColor(root.property('margin') + 1, root.property('margin') + 1)
    print('STEP', i, *middle.getRgb()[:3], *corner.getRgb()[:3])
    if i + 1 == len(steps):
        print('API', view.rendererInterface().graphicsApi())
        app.quit()
    else:
        go(i + 1)
def go(i):
    root.setProperty('smoothness', steps[i][1])
    root.setProperty('ratio', steps[i][2])
    QTimer.singleShot(1200 if i == 0 else 300, lambda: look(i))
go(0)
QTimer.singleShot(30000, app.quit)
app.exec()
"""

TEST = f"""
import QtQuick
import "project/components/media"

Rectangle {{
    property real smoothness: 0
    property real ratio: 0.5
    readonly property int margin: {MARGIN}

    width: {SIZE + 2 * MARGIN}
    height: {SIZE + 2 * MARGIN}
    color: Qt.rgba({BACKGROUND[0]} / 255, {BACKGROUND[1]} / 255, {BACKGROUND[2]} / 255, 1)

    QtObject {{
        id: s

        property QtObject idleColors: QtObject {{ property color clockColor: "white" }}
    }}

    CoverArtwork {{
        x: parent.margin
        y: parent.margin
        settings: s
        diameter: {SIZE}
        source: Qt.resolvedUrl("cover.png")
        smoothness: parent.smoothness
        radiusRatio: parent.ratio
    }}
}}
"""


def near(a: tuple[int, ...], b: tuple[int, ...]) -> bool:
    return all(abs(x - y) <= TOLERANCE for x, y in zip(a, b))


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--python", default=os.environ.get("QTPY", sys.executable))
    args = parser.parse_args()

    if subprocess.run([args.python, "-c", "import PySide6.QtQuick"], capture_output=True).returncode != 0:
        print("SKIPPED: PySide6 not available.")
        return 0
    xvfb = shutil.which("xvfb-run")
    if xvfb is None:
        print("SKIPPED: xvfb-run is not installed (a masked cover needs a real OpenGL renderer).")
        return 0

    work = Path(tempfile.mkdtemp(prefix="cover-test-"))
    try:
        (work / "project").symlink_to(PROJECT)
        (work / "Test.qml").write_text(TEST)
        (work / "render.py").write_text(RENDER)
        env = dict(os.environ, QT_QPA_PLATFORM="xcb", QSG_RHI_BACKEND="opengl", LIBGL_ALWAYS_SOFTWARE="1")
        env.pop("QT_QUICK_BACKEND", None)
        proc = subprocess.run(
            [xvfb, "-a", "-s", "-screen 0 640x480x24", args.python, "-I", str(work / "render.py"),
             str(work), str(HERE / "stubs"), json.dumps(STEPS), json.dumps(COVER)],
            capture_output=True, text=True, timeout=120, env=env)
    finally:
        shutil.rmtree(work, ignore_errors=True)

    problems = []
    seen = 0
    for line in proc.stdout.splitlines():
        parts = line.split()
        if len(parts) != 8 or parts[0] != "STEP":
            continue
        seen += 1
        name = STEPS[int(parts[1])][0]
        middle = tuple(int(v) for v in parts[2:5])
        corner = tuple(int(v) for v in parts[5:8])
        if not near(middle, COVER):
            problems.append(f"{name}: the middle of the cover is {middle}, expected {COVER}")
        if not near(corner, BACKGROUND):
            problems.append(f"{name}: the corner is {corner}, expected the background {BACKGROUND} (not cut round)")
    if seen != len(STEPS):
        problems.append(f"only {seen}/{len(STEPS)} steps were measured: " + (proc.stdout + proc.stderr).strip()[-600:])
    if "OpenGL" not in proc.stdout:
        problems.append("not rendered with OpenGL, so no effect was drawn: " + proc.stdout.strip()[-200:])
    problems += [f"qt warning: {line[:160]}" for line in proc.stderr.splitlines()
                 if "QML" in line or "qml" in line or line.startswith("E|")]

    print(f"{'FAIL' if problems else 'ok  '} cover-artwork: {seen}/{len(STEPS)} steps measured")
    for problem in problems[:12]:
        print("       - " + problem)
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
