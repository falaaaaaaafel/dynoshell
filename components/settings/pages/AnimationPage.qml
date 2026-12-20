import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    // Speed and preset only matter while animations play.
    readonly property bool motionOn:
        root.preferences.animationsEnabled && !root.preferences.reducedMotion

    readonly property var presets: [
        { id: "snappy", label: "Snappy", icon: "speed" },
        { id: "smooth", label: "Smooth", icon: "wind" },
        { id: "gentle-spring", label: "Gentle spring", icon: "leaf" }
    ]

    SettingsToggle {
        settings: root.settings
        title: "Enable animations"
        icon: "animation"
        description: "Enable animated transitions throughout the shell."

        value: root.preferences.animationsEnabled

        onValueEdited: value =>
            root.preferences.animationsEnabled = value
    }

    SettingsToggle {
        settings: root.settings
        title: "Reduced motion"
        icon: "eye"
        description: "Minimize animated movement."

        value: root.preferences.reducedMotion

        onValueEdited: value =>
            root.preferences.reducedMotion = value
    }

    SettingsToggle {
        settings: root.settings
        title: "Low resource mode"
        icon: "leaf"
        description: "Reduce visual effects and animation workload."

        value: root.preferences.lowResourceMode

        onValueEdited: value =>
            root.preferences.lowResourceMode = value
    }

    SettingsSlider {
        settings: root.settings

        title: "Animation speed"
        icon: "speed"
        enabled: root.motionOn

        value: root.preferences.motionSpeed

        minimum: 0.5
        maximum: 2.0
        stepSize: 0.05
        decimals: 2
        unit: "×"

        onValueEdited: value =>
            root.preferences.motionSpeed = value
    }

    SettingsChoice {
        settings: root.settings

        title: "Motion preset"
        description: "How movements start and settle."
        icon: "animation"

        enabled: root.motionOn
        opacity: enabled ? 1 : 0.45

        options: root.presets.map(preset => ({
            value: preset.id,
            label: preset.label,
            icon: preset.icon
        }))
        value: root.preferences.motionPreset

        onValueEdited: next => root.preferences.motionPreset = next
    }

    // Older settings files can hold a preset that has no button here.
    Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.WordWrap

        visible: !root.presets.some(preset => preset.id === root.preferences.motionPreset)

        text: root.preferences.motionPreset === "reduced-motion"
            ? "The current preset turns animations off. Pick a preset above to turn them back on."
            : "The current preset is \"" + root.preferences.motionPreset + "\". Pick a preset above to change it."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }
}
