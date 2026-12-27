import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland

// The screenshot bar over everything, one window per screen. No window exists
// while it is closed.
Item {
    id: root

    required property var settings
    // CaptureManager.
    required property var manager

    signal folderRequested()

    width: 0
    height: 0
    visible: false

    // For tests.
    function windowAt(index) { return windows.objectAt(index) }

    Instantiator {
        id: windows

        model: root.manager.choosing || root.manager.phase === "counting" ? Quickshell.screens : []

        delegate: PanelWindow {
            id: layer

            required property var modelData

            readonly property bool counting: root.manager.phase === "counting"
            readonly property alias stage: stage

            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "transparent"
            surfaceFormat.opaque: false
            exclusionMode: ExclusionMode.Ignore

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "dynoshell-capture"
            WlrLayershell.keyboardFocus: !layer.counting && layer.modelData.name === root.manager.barScreen
                ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            // While it counts everything below can be used.
            mask: layer.counting ? nothing : null
            Region { id: nothing }

            CaptureStage {
                id: stage

                anchors.fill: parent
                visible: !layer.counting
                focus: true
                settings: root.settings
                manager: root.manager
                screenName: layer.modelData.name
                onFolderRequested: root.folderRequested()
            }

            Rectangle {
                visible: layer.counting && layer.modelData.name === root.manager.barScreen
                anchors.centerIn: parent
                width: 132
                height: 132
                radius: 66
                color: "#B0000000"

                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    text: root.manager.counted
                    color: "white"
                    font.family: root.settings.fontFamily
                    font.pixelSize: 64
                    font.weight: Font.DemiBold
                }
            }
        }
    }
}
