import QtQuick
import Quickshell
import Quickshell.Wayland

// One row of pixels at the middle of the top edge, there only while an app
// fills the screen: the pointer that stays against it calls the Island.
PanelWindow {
    id: root

    signal pushed()

    anchors.top: true
    implicitWidth: 360
    implicitHeight: 1

    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    surfaceFormat.opaque: false

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dynoshell-edge"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    HoverHandler {
        id: pointer
    }

    // Not for a pointer that only passes.
    Timer {
        interval: 120
        running: pointer.hovered
        onTriggered: root.pushed()
    }
}
