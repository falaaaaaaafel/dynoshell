import QtQuick
import Quickshell.Io

// Stub of Quickshell.Wayland ScreencopyView: a grey stand-in for the copy of
// the screen. Like the real one it draws nothing until its frame has arrived
// (FakeSystem.screencopyReady; true unless a test holds it back).
Rectangle {
    property var captureSource: null
    property bool live: false
    property bool paintCursor: false
    readonly property bool hasContent: FakeSystem.screencopyReady
    // A screen is as large as this item is made; a window has a size of its own.
    readonly property bool ofScreen: captureSource !== null && captureSource.width !== undefined
    readonly property size sourceSize: !hasContent ? Qt.size(0, 0) : ofScreen ? Qt.size(width, height) : Qt.size(300, 200)

    color: hasContent ? "#55606E" : "transparent"
}
