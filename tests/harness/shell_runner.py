"""Starts the real shell.qml (through ShellStart.qml) with the stand-ins in
stubs/. Executed by shell_start_test.py with a Python that has PySide6.
usage: shell_runner.py <import-path> <qml-file> <timeout-seconds>

Quickshell's WlrLayershell settings are attached properties, which a QML
file cannot provide, so that one stand-in is registered here; everything
else lives in stubs/."""
import json
import os
import sys
import tempfile

# One named screen, like a Wayland output (the offscreen default has no name,
# and the lock screen matches screens by name).
_screens = tempfile.NamedTemporaryFile("w", suffix=".json", delete=False)
# SHELL_TEST_SCALE runs the shell on a screen with that display scale, and a
# second screen at 1.0 that every window is moved to and back every
# SHELL_TEST_FLIP_MS ms: a display scale change while the shell is in use.
_scale = float(os.environ.get("SHELL_TEST_SCALE", "1"))
_screen_list = [{"name": "eDP-1", "x": 0, "y": 0, "width": 1280, "height": 800,
                 "logicalDpi": 96, "logicalBaseDpi": 96, "dpr": _scale}]
if _scale != 1:
    _screen_list.append({"name": "HDMI-A-1", "x": 1280, "y": 0, "width": 1280, "height": 800,
                         "logicalDpi": 96, "logicalBaseDpi": 96, "dpr": 1})
json.dump({"screens": _screen_list}, _screens)
_screens.close()
os.environ["QT_QPA_PLATFORM"] = "offscreen:configfile=" + _screens.name
os.environ.setdefault("QT_QUICK_BACKEND", "software")

from PySide6.QtCore import QObject, Property, QTimer, QUrl, QtMsgType, Signal, qInstallMessageHandler
from PySide6.QtGui import QGuiApplication
from PySide6.QtNetwork import QNetworkProxy, QNetworkProxyFactory, QNetworkProxyQuery
from PySide6.QtQml import QQmlApplicationEngine, QmlAnonymous, QmlAttached, QmlElement, QmlUncreatable

TAGS = {
    QtMsgType.QtDebugMsg: "D",
    QtMsgType.QtInfoMsg: "I",
    QtMsgType.QtWarningMsg: "W",
    QtMsgType.QtCriticalMsg: "C",
    QtMsgType.QtFatalMsg: "F",
}


def handler(mode, context, message):
    source = (context.file or "").split("/")[-1]
    print(f"{TAGS[mode]}|{source}:{context.line}|{message}", flush=True)


QML_IMPORT_NAME = "Quickshell.Wayland"
QML_IMPORT_MAJOR_VERSION = 1


@QmlAnonymous
class LayershellAttached(QObject):
    changed = Signal()

    def __init__(self, parent=None):
        super().__init__(parent)
        self._layer = 2
        self._focus = 0
        self._namespace = ""

    def _get_layer(self):
        return self._layer

    def _set_layer(self, value):
        self._layer = value
        self.changed.emit()

    def _get_focus(self):
        return self._focus

    def _set_focus(self, value):
        self._focus = value
        self.changed.emit()

    def _get_namespace(self):
        return self._namespace

    def _set_namespace(self, value):
        self._namespace = value
        self.changed.emit()

    layer = Property(int, _get_layer, _set_layer, notify=changed)
    keyboardFocus = Property(int, _get_focus, _set_focus, notify=changed)
    namespace = Property(str, _get_namespace, _set_namespace, notify=changed)


@QmlElement
@QmlUncreatable("WlrLayershell only has attached properties.")
@QmlAttached(LayershellAttached)
class WlrLayershell(QObject):
    @staticmethod
    def qmlAttachedProperties(self, owner):
        return LayershellAttached(owner)


# A test must never reach the internet (the weather popup fetches when it opens).
class OfflineProxyFactory(QNetworkProxyFactory):
    def queryProxy(self, query=QNetworkProxyQuery()):
        if query.peerHostName() in ("127.0.0.1", "localhost"):
            return [QNetworkProxy(QNetworkProxy.NoProxy)]
        return [QNetworkProxy(QNetworkProxy.HttpProxy, "127.0.0.1", 9)]


qInstallMessageHandler(handler)
app = QGuiApplication(sys.argv)
_proxy_factory = OfflineProxyFactory()
QNetworkProxyFactory.setApplicationProxyFactory(_proxy_factory)

engine = QQmlApplicationEngine()
engine.addImportPath(sys.argv[1])
engine.warnings.connect(lambda errors: [print("W|engine|" + e.toString(), flush=True) for e in errors])
engine.load(QUrl.fromLocalFile(sys.argv[2]))

if not engine.rootObjects():
    print("E|load|the driver did not load", flush=True)
    sys.exit(3)

engine.rootObjects()[0].finished.connect(app.quit)

_flips = {"n": 0}


def _flip_scale():
    _flips["n"] += 1
    target = app.screens()[_flips["n"] % len(app.screens())]
    for window in app.topLevelWindows():
        window.setScreen(target)


if _scale != 1:
    _flipper = QTimer()
    _flipper.timeout.connect(_flip_scale)
    _flipper.start(int(os.environ.get("SHELL_TEST_FLIP_MS", "130")))
QTimer.singleShot(int(float(sys.argv[3]) * 1000), lambda: (print("E|timeout|", flush=True), app.exit(4)))
code = app.exec()
os.unlink(_screens.name)
sys.exit(code)
