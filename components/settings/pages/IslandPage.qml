import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below), R53: the page was one long list.
    readonly property var tabs: [{ id: "layout", label: "Position" }, { id: "idle", label: "Idle display" }, { id: "around", label: "Around the Island" }]
    property string currentTab: "layout"

    SettingsTabPane {
        tab: "layout"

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
    }

    SettingsTabPane {
        tab: "idle"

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
            description: "While a player has a track (playing or paused), the idle Island shows its round cover left of the clock. The pill module shows the cover on its left end; the waveform has its own pill (below)."

            value: root.preferences.idleMediaMiniEnabled

            onValueEdited: value =>
                root.preferences.idleMediaMiniEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Waveform pill"
            icon: "media"
            description: "A small pill right of the Island with a waveform that moves while music plays. Click it to open the Control Centre."

            enabled: root.preferences.idleMediaMiniEnabled
            value: root.preferences.waveformPillEnabled

            onValueEdited: value =>
                root.preferences.waveformPillEnabled = value
        }
    }

    SettingsTabPane {
        tab: "around"

        SettingsSection {
            settings: root.settings
            heading: "Around the Island"
            icon: "layers"
            description: "The small pills beside the resting Island and the signs inside it. Turn off what you do not use; the preview follows."
        }

        IslandPartsPreview {
            settings: root.settings
            preferences: root.preferences
        }

        SettingsToggle {
            settings: root.settings

            title: "System tray"
            icon: "apps"
            description: "Icons of background apps in a pill left of the Island."

            value: root.preferences.systemTrayEnabled

            onValueEdited: value =>
                root.preferences.systemTrayEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Workspace pill"
            icon: "layouts"
            description: "The workspaces as dots and the current number, left of the Island. Click a dot to switch."

            value: root.preferences.workspacePillEnabled

            onValueEdited: value =>
                root.preferences.workspacePillEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Number on workspace switch"
            icon: "swap"
            description: "For a moment after a switch, the Island turns into the number of the new workspace."

            value: root.preferences.workspaceBadgeEnabled

            onValueEdited: value =>
                root.preferences.workspaceBadgeEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Microphone and recording dots"
            icon: "mic"
            description: "A red dot while an app uses the microphone, an orange one while the screen is recorded."

            value: root.preferences.privacyDotsEnabled

            onValueEdited: value =>
                root.preferences.privacyDotsEnabled = value
        }

        SettingsToggle {
            settings: root.settings

            title: "Charging sign"
            icon: "bolt"
            description: "A bolt next to the clock while charging, a dot while plugged in and full."

            value: root.preferences.chargeIndicatorEnabled

            onValueEdited: value =>
                root.preferences.chargeIndicatorEnabled = value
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
}
