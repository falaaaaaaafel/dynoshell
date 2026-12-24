import QtQuick
import "../theme"

SmoothRectangle {
    id: root

    required property var controller

    // A notch hangs from the edge of the screen, and its shadow has no upper
    // end either: it goes on above the edge, out of sight.
    readonly property real shadowRise: root.hang * (root.controller.settings.shadowBottomExtent + root.radius)

    //Global shadow
    GlobalShadow {
        anchors.fill: parent
        anchors.topMargin: -root.shadowRise

        z: -1

        shadowSettings: root.controller.settings.shadowSettings

        cornerRadius: root.roundRadius
    }

    // Surface appearance
    color: controller.settings.idleColors.surfaceColor

    border.width: controller.settings.surfaceOutlineEnabled ? controller.settings.surfaceOutlineWidth : 0

    border.color: controller.settings.idleColors.outlineColor

    // =================================
    // UNIFIED MORPH CORNER RADIUS
    // =================================

    radius: controller.surfaceCornerRadius

    // =================================
    // SHAPE
    // =================================

    smoothness: controller.settings.cornerSmoothness
    hang: controller.settings.notchAmount
}