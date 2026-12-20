import QtQuick
import QtQml
import Quickshell
import Quickshell.Wayland

// One background-layer window per screen with that screen's wallpaper.
// No window exists while the wallpaper is off.
Item {
    id: root

    property bool turnedOn: false
    property var manager: null
    property string fillName: "fill"
    property color backgroundColor: "#101014"
    property real dim: 0
    property bool animate: true
    // How many wallpaper windows exist now (0 while off). Counted from the
    // add/remove signals: Instantiator does not announce `count` going to 0.
    property int windowCount: 0

    width: 0
    height: 0
    visible: false

    Instantiator {
        id: windows

        onObjectAdded: root.windowCount++
        onObjectRemoved: root.windowCount--
        model: root.turnedOn && root.manager !== null ? Quickshell.screens : []

        delegate: PanelWindow {
            required property var modelData

            screen: modelData

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            exclusionMode: ExclusionMode.Ignore
            color: root.backgroundColor

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "dynoshell-wallpaper"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            WallpaperView {
                anchors.fill: parent

                path: root.manager ? root.manager.pathFor(modelData.name) : ""
                fillName: root.fillName
                backgroundColor: root.backgroundColor
                dim: root.dim
                pixelRatio: modelData.devicePixelRatio || 1
                animate: root.animate
            }
        }
    }
}
