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
        heading: "Place"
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

    SettingsSection {
        settings: root.settings
        heading: "Units"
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
