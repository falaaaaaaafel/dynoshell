"""Runs the generated Harness.qml headlessly. Executed by run.py with a Python
that has PySide6 installed. usage: qt_runner.py <import-path> <qml-file> <timeout-seconds>"""
import os
import sys

os.environ.setdefault("QT_QPA_PLATFORM", "offscreen")
os.environ.setdefault("QT_QUICK_BACKEND", "software")

from PySide6.QtCore import QTimer, QUrl, QtMsgType, qInstallMessageHandler
from PySide6.QtCore import QPoint, Qt
from PySide6.QtGui import QGuiApplication
from PySide6.QtTest import QTest
from PySide6.QtNetwork import QNetworkProxy, QNetworkProxyFactory, QNetworkProxyQuery
from PySide6.QtQuick import QQuickView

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


qInstallMessageHandler(handler)
app = QGuiApplication(sys.argv)

# The Weather popup fetches from a public API when it opens. A test must never
# reach the internet, so route every non-loopback request to a closed local
# port: it then fails immediately and locally, like a machine that is offline.
# Loopback stays open for the local servers used by service tests.
class OfflineProxyFactory(QNetworkProxyFactory):
    def queryProxy(self, query=QNetworkProxyQuery()):
        if query.peerHostName() in ("127.0.0.1", "localhost"):
            return [QNetworkProxy(QNetworkProxy.NoProxy)]
        return [QNetworkProxy(QNetworkProxy.HttpProxy, "127.0.0.1", 9)]


_proxy_factory = OfflineProxyFactory()
QNetworkProxyFactory.setApplicationProxyFactory(_proxy_factory)
view = QQuickView()
view.engine().addImportPath(sys.argv[1])
view.setSource(QUrl.fromLocalFile(sys.argv[2]))

if view.status() != QQuickView.Status.Ready:
    for error in view.errors():
        print("E|load|" + error.toString(), flush=True)
    sys.exit(3)

view.show()
view.rootObject().finished.connect(app.quit)


def move_pointer(x, y):
    QTest.mouseMove(view, QPoint(int(x), int(y)))


def click_at(x, y):
    QTest.mouseClick(view, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, QPoint(int(x), int(y)))


def drag_from_to(x1, y1, x2, y2):
    """A real press, a few moves and a release, as a hand dragging."""
    start = QPoint(int(x1), int(y1))
    QTest.mousePress(view, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, start)
    steps = 8
    for step in range(1, steps + 1):
        x = int(x1 + (x2 - x1) * step / steps)
        y = int(y1 + (y2 - y1) * step / steps)
        QTest.mouseMove(view, QPoint(x, y), 15)
    QTest.mouseRelease(view, Qt.MouseButton.LeftButton, Qt.KeyboardModifier.NoModifier, QPoint(int(x2), int(y2)), 15)


def press_key(key, modifiers):
    QTest.keyClick(view, Qt.Key(int(key)), Qt.KeyboardModifier(int(modifiers)))


def type_text(text):
    for character in text:
        QTest.keyClick(view, character)


# Only the island harness asks for a real pointer; the service tests do not.
_root = view.rootObject()
if _root.metaObject().indexOfSignal("pointerRequested(double,double)") >= 0:
    _root.pointerRequested.connect(move_pointer)
if _root.metaObject().indexOfSignal("clickRequested(double,double)") >= 0:
    _root.clickRequested.connect(click_at)
if _root.metaObject().indexOfSignal("dragRequested(double,double,double,double)") >= 0:
    _root.dragRequested.connect(drag_from_to)
if _root.metaObject().indexOfSignal("keyRequested(int,int)") >= 0:
    _root.keyRequested.connect(press_key)
if _root.metaObject().indexOfSignal("typeRequested(QString)") >= 0:
    _root.typeRequested.connect(type_text)
QTimer.singleShot(int(sys.argv[3]) * 1000, lambda: (print("TIMEOUT", flush=True), app.quit()))
app.exec()
