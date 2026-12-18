
import QtQuick
import "../layout"
import "../animations"
import "../theme"

Item {
    id: root

    // =================================
    // REQUIRED PROPERTIES
    // =================================

    required property var settings
    required property var manager
    required property bool moduleOpen
    required property bool systemTrayReady

    signal activated()
    signal clearAllRequested()

    // =================================
    // STATE
    // =================================

    readonly property bool hasNotifications:
        manager.hasNotifications

    readonly property bool pointerHovered:
        pillHover.hovered

    // =================================
    // GEOMETRY
    // =================================

    width: settings.notificationCentreHeight
    height: settings.notificationCentreHeight

    // =================================
    // VISIBILITY
    // =================================

    opacity:
        hasNotifications
        && systemTrayReady
        && !moduleOpen
        ? 1
        : 0

    // Retain the item while its fade-out is running.
    visible:
        hasNotifications
        || opacity > 0.001

    enabled:
        hasNotifications
        && systemTrayReady
        && !moduleOpen

    z: 4

    // =================================
    // SHADOW
    // =================================

    GlobalShadow {
        anchors.fill: notificationPillSurface

        z: -1

        shadowSettings:
            root.settings.shadowSettings

        cornerRadius:
            notificationPillSurface.radius
    }

    // =================================
    // SURFACE
    // =================================

    Rectangle {
        id: notificationPillSurface

        anchors.fill: parent

        radius:
            root.settings.capsuleRadius(
                width,
                height
            )

        color:
            root.settings.idleColors.surfaceColor

        border.width:
            root.settings.surfaceOutlineEnabled
            ? root.settings.surfaceOutlineWidth
            : 0

        border.color:
            root.settings.idleColors.outlineColor
    }

    // =================================
    // NOTIFICATION ICON
    // =================================

    AdaptiveIcon {
        anchors.centerIn: parent

        width:
            root.settings.notificationCentreIconSize

        height: width

        settings: root.settings

        source:
            Qt.resolvedUrl(
                "../../assets/icons/control-centre/notifications.svg"
            )

        tintColor:
            root.settings.popupColors.common.accent
    }

    // =================================
    // POINTER
    // =================================

    HoverHandler {
        id: pillHover

        enabled: root.enabled
        blocking: false
    }

    MouseArea {
        id: pillMouseArea

        anchors.fill: parent

        z: 10

        enabled: root.enabled

        acceptedButtons:
            Qt.LeftButton
            | Qt.RightButton

        preventStealing: true

        cursorShape: Qt.PointingHandCursor

        onClicked: mouse => {
            if (mouse.button === Qt.LeftButton) {
                root.activated()
                return
            }

            if (mouse.button === Qt.RightButton) {
                root.clearAllRequested()
                return
            }
        }
    }

    // =================================
    // ANIMATION
    // =================================

    Behavior on opacity {
        enabled:
            root.settings.motion.global.motionEnabled

        IslandTransitionAnimation {
            settings: root.settings
            channel: "pill"

            durationOverride:
                root.settings.systemTrayFadeDuration
        }
    }
}
  