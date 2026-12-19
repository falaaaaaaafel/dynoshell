import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences
    property var notificationManager: null

    width: parent ? parent.width : 400
    spacing: 18

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Popup geometry"
        color: root.settings.popupColors.common.text
        font.pixelSize: 20
        font.weight: Font.Medium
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

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Control Centre"
        color: root.settings.popupColors.common.text
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    SettingsToggle {
        settings: root.settings

        title: "Large media card"
        description: "Show the track artwork as a blurred, darkened background."

        value: root.preferences.controlCentreMediaLarge

        onValueEdited: value =>
            root.preferences.controlCentreMediaLarge = value
    }

    SettingsChoice {
        settings: root.settings

        title: "Caffeine turns itself off after"
        options: [
            { value: "0", label: "Never" },
            { value: "30", label: "30 min" },
            { value: "60", label: "1 hour" },
            { value: "120", label: "2 hours" }
        ]

        value: String(root.preferences.caffeineAutoStopMinutes)

        onValueEdited: nextValue =>
            root.preferences.caffeineAutoStopMinutes = Number(nextValue)
    }

    SettingsToggle {
        settings: root.settings

        title: "Record clipboard history"
        description: "Keeps what you copy (text and images) in the Input popup. Password-manager copies are skipped. Turn off to stop recording; existing history stays until you clear it."

        value: root.preferences.clipboardRecordingEnabled

        onValueEdited: value =>
            root.preferences.clipboardRecordingEnabled = value
    }

    SettingsToggle {
        settings: root.settings

        title: "Hide Mako's own banners"
        description: "Stops each notification appearing twice. Needs the dynoshell mode in your Mako config (docs/MAKO.md)."

        value: root.preferences.notificationSuppressDaemonBanners

        onValueEdited: value =>
            root.preferences.notificationSuppressDaemonBanners = value
    }

    Column {
        id: makoConfigBox

        width: parent.width
        spacing: 8
        visible: root.notificationManager !== null

        // Checked each time this page opens.
        onVisibleChanged: if (visible && root.notificationManager) root.notificationManager.checkMakoConfig()

        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.WordWrap

            readonly property string state:
                root.notificationManager ? root.notificationManager.makoConfigState : "unknown"

            text: state === "ok"
                ? "Mako config: ready (dynoshell and do-not-disturb modes found)."
                : state === "missing"
                  ? "Mako config: the dynoshell mode is missing, so Mako still draws a second banner."
                  : state === "nofile"
                    ? "Mako config: no file found, so Mako still draws a second banner."
                    : "Mako config: checking..."

            color: state === "ok"
                ? root.settings.popupColors.common.secondaryText
                : root.settings.popupColors.common.error

            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }

        SettingsButton {
            settings: root.settings

            label: "Add to Mako config"
            prominent: true

            visible: root.notificationManager
                && root.notificationManager.makoConfigState !== "ok"
                && root.notificationManager.makoConfigState !== "unknown"

            onClicked: root.notificationManager.installMakoConfig()
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width
            wrapMode: Text.WordWrap

            visible: text !== ""
            text: root.notificationManager ? root.notificationManager.makoConfigMessage : ""

            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 10
        }
    }

    SettingsToggle {
        settings: root.settings

        title: "Do Not Disturb schedule"
        description: "Turn Do Not Disturb on and off automatically. Do Not Disturb you switched on yourself is left alone when the window ends."

        value: root.preferences.dndScheduleEnabled

        onValueEdited: value =>
            root.preferences.dndScheduleEnabled = value
    }

    SettingsTextField {
        settings: root.settings

        title: "Schedule starts at"
        description: "24-hour time, e.g. 22:00."
        placeholder: "22:00"
        maximumLength: 5

        value: root.preferences.dndScheduleStart

        onValueEdited: nextValue =>
            root.preferences.dndScheduleStart = nextValue
    }

    SettingsTextField {
        settings: root.settings

        title: "Schedule ends at"
        description: "If this is earlier than the start, the window crosses midnight."
        placeholder: "07:00"
        maximumLength: 5

        value: root.preferences.dndScheduleEnd

        onValueEdited: nextValue =>
            root.preferences.dndScheduleEnd = nextValue
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Weather"
        color: root.settings.popupColors.common.text
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    SettingsTextField {
        settings: root.settings

        title: "Location"
        description: "City to show. Only the part before the first comma is searched."
        placeholder: "e.g. Jakarta"

        value: root.preferences.weatherLocationName

        onValueEdited: nextValue =>
            root.preferences.weatherLocationName = nextValue
    }

    SettingsTextField {
        settings: root.settings

        title: "Country code"
        description: "Two-letter code (ID, US, DE...) to narrow the search. Leave empty to search worldwide."
        placeholder: "worldwide"
        maximumLength: 2

        value: root.preferences.weatherCountryCode

        onValueEdited: nextValue =>
            root.preferences.weatherCountryCode = nextValue.toUpperCase()
    }

    SettingsChoice {
        settings: root.settings

        title: "Temperature"
        options: [
            { value: "celsius", label: "Celsius" },
            { value: "fahrenheit", label: "Fahrenheit" }
        ]

        value: root.preferences.weatherTemperatureUnit

        onValueEdited: nextValue =>
            root.preferences.weatherTemperatureUnit = nextValue
    }

    SettingsChoice {
        settings: root.settings

        title: "Wind speed"
        options: [
            { value: "kmh", label: "km/h" },
            { value: "ms", label: "m/s" },
            { value: "mph", label: "mph" },
            { value: "kn", label: "knots" }
        ]

        value: root.preferences.weatherWindSpeedUnit

        onValueEdited: nextValue =>
            root.preferences.weatherWindSpeedUnit = nextValue
    }
}
