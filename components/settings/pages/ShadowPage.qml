import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    SettingsToggle {
        settings: root.settings

        title: "Enable shadows"

        description:
            "Control shadows across all shared surfaces."

        value:
            root.preferences.shadowEnabled

        onValueEdited: value =>
            root.preferences.shadowEnabled = value
    }

    SettingsSlider {
        settings: root.settings
        enabled: root.preferences.shadowEnabled

        title: "Opacity"

        value:
            root.preferences.shadowOpacity

        minimum: 0
        maximum: 1
        stepSize: 0.01
        decimals: 2

        onValueEdited: value =>
            root.preferences.shadowOpacity = value
    }

    SettingsSlider {
        settings: root.settings
        enabled: root.preferences.shadowEnabled

        title: "Blur"

        value:
            root.preferences.shadowBlur

        minimum: 0
        maximum: 48
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowBlur = value
    }

    SettingsSlider {
        settings: root.settings
        enabled: root.preferences.shadowEnabled

        title: "Spread"

        value:
            root.preferences.shadowSpread

        minimum: 0
        maximum: 16
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowSpread = value
    }

    SettingsSlider {
        settings: root.settings
        enabled: root.preferences.shadowEnabled

        title: "Horizontal offset"

        value:
            root.preferences.shadowOffsetX

        minimum: -24
        maximum: 24
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowOffsetX = value
    }

    SettingsSlider {
        settings: root.settings
        enabled: root.preferences.shadowEnabled

        title: "Vertical offset"

        value:
            root.preferences.shadowOffsetY

        minimum: -24
        maximum: 24
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowOffsetY = value
    }
}
