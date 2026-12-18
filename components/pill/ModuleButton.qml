import QtQuick
import "../animations"
import "../layout"

Item {
    id: root

    required property var settings

    property string moduleId: ""
    property url imageSource: ""
    property string label: ""

    property bool tintIcon: true
    property bool active: false

    signal activated(string moduleId)

    readonly property bool highlighted:
        active
        || pointerHover.hovered
        || pointerTap.pressed

    implicitWidth: buttonContent.implicitWidth
    implicitHeight: settings.moduleHeight

    width: implicitWidth
    height: implicitHeight

    // Bring hovered module above neighbouring modules.
    z: root.highlighted ? 1 : 0

    // =================================
    // CONTENT
    // =================================

    AdaptivePillContent {
        id: buttonContent

        settings: root.settings

        x: (root.width - width) / 2
        y: (root.height - height) / 2

        tintEnabled: root.tintIcon

        iconContainerColor:
            root.settings.pillColors.clearSurfaceColor

        iconTintColor:
            root.highlighted
            ? root.settings.pillColors.activeColor
            : root.settings.pillColors.moduleIconColor

        textColor:
            root.highlighted
            ? root.settings.pillColors.activeColor
            : root.settings.pillColors.moduleLabelColor

        label: root.label
        iconSource: root.imageSource

        iconPlacement: "start"

        fontPixelSize:
            root.settings.moduleTextFontSize

        fontWeight:
            root.settings.mediumFontWeight

        maximumWidth:
            root.settings.adaptivePillMaximumWidth

        // ---------------------------------
        // COLOR MOTION
        // ---------------------------------

        Behavior on iconTintColor {
            enabled:
                root.settings.motion.global.motionEnabled
                && root.settings.motion.colors.enabled

            IslandColorAnimation {
                settings: root.settings
                channel: "pill-color"
            }
        }

        Behavior on textColor {
            enabled:
                root.settings.motion.global.motionEnabled
                && root.settings.motion.colors.enabled

            IslandColorAnimation {
                settings: root.settings
                channel: "pill-color"
            }
        }

        // ---------------------------------
        // INTERACTION SCALE
        // ---------------------------------

        scale:
            pointerTap.pressed
            ? root.settings.motion.pill.resolvedPressedScale
            : pointerHover.hovered
                ? root.settings.motion.pill.resolvedHoverScale
                : 1.0

        transformOrigin: Item.Center

        Behavior on scale {
            enabled:
                root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                settings: root.settings

                channel:
                    pointerTap.pressed
                    ? "pill-pressed"
                    : "pill"
            }
        }
    }

    // =================================
    // INTERACTION
    // =================================

    HoverHandler {
        id: pointerHover

        enabled: root.enabled

        blocking: false

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: pointerTap

        enabled: root.enabled

        acceptedButtons: Qt.LeftButton

        onTapped:
            root.activated(root.moduleId)
    }
}