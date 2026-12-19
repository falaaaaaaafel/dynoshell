import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    SettingsSection {
        settings: root.settings
        heading: "Distance from the Island"
    }

    SettingsSlider {
        settings: root.settings

        title: "Dashboard gap"

        value: root.preferences.dashboardPopupGap
        minimum: 0
        maximum: 40
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.dashboardPopupGap = Math.round(value)
    }

    SettingsSlider {
        settings: root.settings

        title: "Spotlight gap"

        value: root.preferences.spotlightPopupGap
        minimum: 0
        maximum: 40
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.spotlightPopupGap = Math.round(value)
    }

    SettingsSection {
        settings: root.settings
        heading: "Width"
    }

    SettingsSlider {
        settings: root.settings

        title: "Dashboard width"

        value: root.preferences.dashboardPopupWidth
        minimum: 360
        maximum: 640
        stepSize: 10
        unit: " px"

        onValueEdited: value =>
            root.preferences.dashboardPopupWidth = Math.round(value)
    }

    SettingsToggle {
        settings: root.settings

        title: "Match Pill Module width"
        description: "Use the same width as the active Pill Module."

        value:
            root.preferences.spotlightPopupMatchModuleWidth

        onValueEdited: value =>
            root.preferences.spotlightPopupMatchModuleWidth = value
    }

    SettingsSlider {
        settings: root.settings

        enabled:
            !root.preferences.spotlightPopupMatchModuleWidth

        opacity:
            enabled ? 1.0 : 0.45

        title: "Spotlight width"

        value: root.preferences.spotlightPopupWidth
        minimum: 420
        maximum: 800
        stepSize: 10
        unit: " px"

        onValueEdited: value =>
            root.preferences.spotlightPopupWidth = Math.round(value)
    }
}
