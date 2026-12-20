import QtQuick
import "../theme"

Rectangle {
    id: root

    required property var controller

    //Global shadow
    GlobalShadow {
        anchors.fill: parent

        z: -1

        shadowSettings:
            root.controller.settings.shadowSettings

        cornerRadius:
            root.radius
    }

    // Surface appearance
    color: controller.settings.idleColors.surfaceColor

    border.width:
        controller.settings.surfaceOutlineEnabled
        ? controller.settings.surfaceOutlineWidth
        : 0

    border.color: controller.settings.idleColors.outlineColor

    // =================================
    // UNIFIED MORPH CORNER RADIUS
    // =================================

    radius: controller.surfaceCornerRadius

    // Smooth rounded edges while the radius changes in the morph (vertex
    // anti-aliasing: no extra pass).
    antialiasing: true
}