import QtQuick
import "config"

QtObject {
    id: root

    // Global configuration.
    property MotionGlobal global: MotionGlobal {}

    // Geometry and liquid morph.
    property MotionMorph morph: MotionMorph {
        preset: root.global.preset
    }

    // Shell areas.
    property MotionIdle idle: MotionIdle {}
    property MotionPill pill: MotionPill {
        lowResourceMode: root.global.lowResourceMode
    }
    property MotionPopup popup: MotionPopup {}
    property MotionDialog dialog: MotionDialog {}

    // Interactions and visual transitions.
    property MotionInteraction interaction: MotionInteraction {}
    property MotionColor colors: MotionColor {}

    // Specialized popups.
    property MotionInputPopup inputPopup: MotionInputPopup {}
    property MotionControlCentre controlCentre:
        MotionControlCentre {}


    // =========================================
    // CENTRAL DURATION RESOLVER
    // =========================================

    function baseDurationFor(channel) {
        switch (channel) {
        case "idle":
            return idle.hoverDuration

        case "pill":
            return pill.hoverDuration

        case "pill-color":
            return pill.colorDuration

        case "pill-pressed":
            return pill.pressedDuration

        case "popup":
            return popup.transitionDuration

        case "popup-reveal":
            return popup.revealDuration

        case "dialog":
            return dialog.revealDuration

        case "dialog-fade":
            return dialog.fadeDuration

        case "interaction-hover":
            return interaction.hoverDuration

        case "interaction-pressed":
            return interaction.pressedDuration

        case "interaction-selection":
            return interaction.selectionDuration

        case "color":
            return colors.duration

        case "input-popup":
            return inputPopup.revealDuration

        case "input-popup-fade":
            return inputPopup.fadeDuration

        case "control-centre":
            return controlCentre.revealDuration

        case "control-centre-fade":
            return controlCentre.fadeDuration

        case "control-centre-color":
            return controlCentre.colorDuration

        default:
            return global.defaultDuration
        }
    }


    function durationFor(channel) {
        return global.durationFor(
            baseDurationFor(channel)
        )
    }


    // =========================================
    // CENTRAL EASING RESOLVER
    // =========================================

    function easingFor(channel) {
        if (global.useGlobalEasing)
            return global.resolvedEasing

        switch (channel) {
        case "idle":
            return idle.easing

        case "pill":
        case "pill-color":
        case "pill-pressed":
            return pill.easing

        case "popup":
        case "popup-reveal":
            return popup.easing

        case "dialog":
        case "dialog-fade":
            return dialog.easing

        case "interaction-hover":
        case "interaction-pressed":
        case "interaction-selection":
            return interaction.easing

        case "color":
            return colors.easing

        case "input-popup":
        case "input-popup-fade":
            return inputPopup.easing

        case "control-centre":
            case "control-centre-fade":
            case "control-centre-color":
                return controlCentre.easing

        default:
            return global.resolvedEasing
        }
    }

        function overshootFor(channel) {
        if (global.useGlobalEasing) {
            return global.preset === "gentle-spring"
                ? morph.resolvedOvershoot
                : 0
        }

        switch (channel) {
        case "input-popup":
            return inputPopup.overshoot

        default:
            return 0
        }
    }
}