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
        heading: "Position and spacing"
        icon: "spacing"
    }

    SettingsSlider {
        settings: root.settings

        title: "Island top offset"
        icon: "size"
        description: "Distance between the Island and the top edge."

        value: root.preferences.topOffset

        minimum: 8
        maximum: 48
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.topOffset = Math.round(value)
    }

    SettingsSlider {
        settings: root.settings

        title: "Window spacing"
        icon: "spacing"
        description: "Distance between the Island and tiled application windows."

        value: root.preferences.idleWindowGap

        minimum: 0
        maximum: 32
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.idleWindowGap = Math.round(value)
    }

    SettingsSection {
        settings: root.settings
        heading: "Idle display"
        icon: "island"
        description: "What the Island shows while nothing is open."
    }

    SettingsSlider {
        settings: root.settings

        title: "Hover magnification"
        icon: "focus"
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
        icon: "size"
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
        icon: "hud"
        description: "Show a level bar in the idle Island when volume or brightness changes."

        value: root.preferences.idleHudEnabled

        onValueEdited: value =>
            root.preferences.idleHudEnabled = value
    }

    SettingsToggle {
        settings: root.settings

        title: "Mini media player"
        icon: "media"
        description: "While a player has a track (playing or paused), the idle Island shows its round cover on the left and a waveform on the right of the clock. The pill module gets them on its ends."

        value: root.preferences.idleMediaMiniEnabled

        onValueEdited: value =>
            root.preferences.idleMediaMiniEnabled = value
    }

    // Fine-tuning of the idle layout, folded away.
    SettingsExpander {
        settings: root.settings

        title: "Fine-tuning"
        description: "Cover padding and date spacing."
        icon: "size"

        SettingsSlider {
            settings: root.settings

            title: "Cover padding"
            icon: "artwork"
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
            icon: "calendar"
            value: root.preferences.dateSpacing

            minimum: 0
            maximum: 12
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.dateSpacing = Math.round(value)
        }
    }
}
