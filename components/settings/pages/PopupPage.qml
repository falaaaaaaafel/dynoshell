import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below), R53.
    readonly property var tabs: [{ id: "distance", label: "Distance" }, { id: "width", label: "Width" }, { id: "closing", label: "Closing" }]
    property string currentTab: "distance"

    SettingsTabPane {
        tab: "distance"

        PageStage {
            settings: root.settings
            mode: "popups"
            gap: root.preferences.dashboardPopupGap
            widthFraction: (root.preferences.dashboardPopupWidth - 360) / 280
            closeDelay: root.preferences.moduleCloseDelay
        }

        SettingsSection {
            settings: root.settings
            heading: "Distance from the Island"
            icon: "spacing"
        }

        SettingsSlider {
            settings: root.settings

            title: "Dashboard gap"
            icon: "spacing"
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
            icon: "search"
            value: root.preferences.spotlightPopupGap
            minimum: 0
            maximum: 40
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.spotlightPopupGap = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Other popups gap"
            icon: "popups"
            description: "Calendar, weather, notifications, Control Centre, power and keyboard popups."
            value: root.preferences.popupGap
            minimum: 0
            maximum: 40
            stepSize: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.popupGap = Math.round(value)
        }
    }

    SettingsTabPane {
        tab: "width"

        PageStage {
            settings: root.settings
            mode: "popups"
            gap: root.preferences.dashboardPopupGap
            widthFraction: (root.preferences.dashboardPopupWidth - 360) / 280
            closeDelay: root.preferences.moduleCloseDelay
        }

        SettingsSection {
            settings: root.settings
            heading: "Width"
            icon: "size"
        }

        SettingsSlider {
            settings: root.settings

            title: "Dashboard width"
            icon: "size"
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
            icon: "island"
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
            icon: "search"
            value: root.preferences.spotlightPopupWidth
            minimum: 420
            maximum: 800
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.spotlightPopupWidth = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Notification centre width"
            icon: "notifications"
            value: root.preferences.notificationsPopupWidth
            minimum: 340
            maximum: 520
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.notificationsPopupWidth = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Calendar width"
            icon: "calendar"
            value: root.preferences.calendarPopupWidth
            minimum: 340
            maximum: 460
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.calendarPopupWidth = Math.round(value)
        }

        SettingsSlider {
            settings: root.settings

            title: "Weather width"
            icon: "sun"
            value: root.preferences.weatherPopupWidth
            minimum: 340
            maximum: 460
            stepSize: 10
            unit: " px"

            onValueEdited: value =>
                root.preferences.weatherPopupWidth = Math.round(value)
        }
    }

    SettingsTabPane {
        tab: "closing"

        PageStage {
            settings: root.settings
            mode: "popups"
            gap: root.preferences.dashboardPopupGap
            widthFraction: (root.preferences.dashboardPopupWidth - 360) / 280
            closeDelay: root.preferences.moduleCloseDelay
        }

        SettingsSection {
            settings: root.settings
            heading: "Closing"
            icon: "speed"
        }

        SettingsSlider {
            settings: root.settings

            title: "Close delay"
            icon: "clock"
            description: "How long the open Island waits after the pointer leaves before it closes. Longer is more forgiving, shorter feels snappier."
            value: root.preferences.moduleCloseDelay
            minimum: 150
            maximum: 2000
            stepSize: 50
            unit: " ms"

            onValueEdited: value =>
                root.preferences.moduleCloseDelay = Math.round(value)
        }
    }
}
