import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    // What is wrong with the typed country code; empty when it is fine.
    property string countryProblem: ""

    PageStage {
        settings: root.settings
        mode: "weather"
        label: root.preferences.weatherTemperatureUnit === "fahrenheit" ? "75 °F" : "24 °C"
    }

    SettingsSection {
        settings: root.settings
        heading: "Place"
        icon: "location"
    }

    SettingsTextField {
        settings: root.settings

        title: "Location"
        icon: "location"
        description: "City to show. Only the part before the first comma is searched."
        placeholder: "e.g. Jakarta"

        value: root.preferences.weatherLocationName

        onValueEdited: nextValue =>
            root.preferences.weatherLocationName = nextValue
    }

    SettingsTextField {
        settings: root.settings

        title: "Country code"
        icon: "location"
        description: "Two-letter code (ID, US, DE...) to narrow the search. Leave empty to search worldwide."
        placeholder: "worldwide"
        maximumLength: 2

        value: root.preferences.weatherCountryCode
        problem: root.countryProblem

        // Two letters or nothing, like the settings file accepts; anything
        // else would be replaced by the default at the next start.
        onValueEdited: nextValue => {
            if (!/^([A-Za-z]{2})?$/.test(nextValue)) {
                root.countryProblem = "\"" + nextValue + "\" is not a two-letter country code, for example DE or US. Leave it empty to search worldwide."
                return
            }

            root.countryProblem = ""
            root.preferences.weatherCountryCode = nextValue.toUpperCase()
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Units"
        icon: "thermometer"
    }

    SettingsChoice {
        settings: root.settings

        title: "Temperature"
        icon: "thermometer"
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
        icon: "wind"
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
