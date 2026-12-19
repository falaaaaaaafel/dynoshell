import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Idle & Layout"
        color: root.settings.popupColors.common.text
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    SettingsSlider {
        settings: root.settings

        title: "Hover magnification"
        description: "Content scale when the Idle surface is hovered."

        value: root.preferences.hoverContentScale

        minimum: 1.0
        maximum: 1.4
        stepSize: 0.01
        decimals: 2
        unit: "×"

        onValueEdited: value =>
            root.preferences.hoverContentScale = value
    }

    SettingsSlider {
        settings: root.settings

        title: "Vertical content inset"

        value: root.preferences.hoverContentVerticalInset

        minimum: 0
        maximum: 12
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.hoverContentVerticalInset = Math.round(value)
    }

    SettingsToggle {
        settings: root.settings

        title: "Volume and brightness HUD"
        description: "Show a level bar in the idle Island when volume or brightness changes."

        value: root.preferences.idleHudEnabled

        onValueEdited: value =>
            root.preferences.idleHudEnabled = value
    }

    SettingsToggle {
        settings: root.settings

        title: "Mini media player"
        description: "While a player has a track (playing or paused), the idle Island shows its round cover on the left and a waveform on the right of the clock. The pill module gets them on its ends."

        value: root.preferences.idleMediaMiniEnabled

        onValueEdited: value =>
            root.preferences.idleMediaMiniEnabled = value
    }

    SettingsToggle {
        settings: root.settings

        title: "Colours from the artwork"
        description: "While a track is playing, the system accent follows the colour of its cover. It returns to your accent theme when nothing plays."

        value: root.preferences.mediaAccentEnabled

        onValueEdited: value =>
            root.preferences.mediaAccentEnabled = value
    }

    SettingsSlider {
        settings: root.settings

        title: "Cover padding"
        description: "Gap between the round cover and the edge of the surface. Smaller values give a bigger cover."

        value: root.preferences.idleMediaArtPadding

        minimum: 0
        maximum: 8
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.idleMediaArtPadding = Math.round(value)
    }

    SettingsSlider {
        settings: root.settings

        title: "Date spacing"

        value: root.preferences.dateSpacing

        minimum: 0
        maximum: 12
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.dateSpacing = Math.round(value)
    }
}
