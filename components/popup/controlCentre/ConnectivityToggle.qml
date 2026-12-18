
import QtQuick
import "../../animations"

Rectangle {
    id: root

    required property var settings
    required property bool checked
    required property bool available

    signal toggled(bool checked)

    width:
        root.settings.controlCentreRadioToggleWidth

    height:
        root.settings.controlCentreRadioToggleHeight

    z: 3
    visible: true
    opacity: 1

    radius:
        root.settings.capsuleRadius(width, height)

    // ON: accent surface.
    // OFF: elevated surface, distinguishable from OLED background.
    color:
        root.checked
        ? root.settings.popupColors.controlCentre.accent
        : root.settings.popupColors.controlCentre.elevated

    border.width:
        root.settings.controlCentreRadioToggleBorderWidth

    border.color:
        root.checked
        ? root.settings.popupColors.controlCentre.accent
        : root.settings.popupColors.controlCentre.outline

    antialiasing: true

    Behavior on color {
        enabled:
            root.settings.motion.global.motionEnabled
            && root.settings.motion.controlCentre.enabled

        IslandColorAnimation {
            settings: root.settings
            channel: "control-centre-color"
        }
    }

    // =================================
    // SWITCH THUMB
    // =================================

    Rectangle {
        id: thumb

        z: 1

        width:
            root.settings.controlCentreRadioToggleThumbSize

        height: width

        y: (root.height - height) / 2

        x:
            root.checked
            ? root.width
                - width
                - root.settings.controlCentreRadioToggleInset
            : root.settings.controlCentreRadioToggleInset

        radius:
            root.settings.capsuleRadius(width, height)

        color:
            root.checked
            ? root.settings.popupColors.common.textOnAccent
            : root.settings.popupColors.controlCentre.text

        antialiasing: true

        Behavior on x {
            enabled:
                root.settings.motion.global.motionEnabled
                && root.settings.motion.controlCentre.enabled

            IslandTransitionAnimation {
                settings: root.settings
                channel: "control-centre"
            }
        }

        Behavior on color {
            enabled:
                root.settings.motion.global.motionEnabled
                && root.settings.motion.controlCentre.enabled

            IslandColorAnimation {
                settings: root.settings
                channel: "control-centre-color"
            }
        }
    }

    // =================================
    // INTERACTION
    // =================================

    HoverHandler {
        cursorShape:
            root.available
            ? Qt.PointingHandCursor
            : Qt.ArrowCursor
    }

    TapHandler {
        enabled: root.available

        acceptedButtons: Qt.LeftButton

        onTapped:
            root.toggled(!root.checked)
    }
}
