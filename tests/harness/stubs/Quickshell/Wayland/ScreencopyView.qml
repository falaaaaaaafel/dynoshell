import QtQuick

// Stub of Quickshell.Wayland ScreencopyView: a grey stand-in for the copy of
// the screen.
Rectangle {
    property var captureSource: null
    property bool live: false
    property bool paintCursor: false
    readonly property bool hasContent: true

    color: "#55606E"
}
