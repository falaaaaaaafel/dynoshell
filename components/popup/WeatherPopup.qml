
import QtQuick
import QtQml
import "../layout"
import "../animations/containers"

Item {
    id: root

    required property var settings

    property real sharedSurfaceParentRadius:
        settings.weatherPopupRadius

    property real sharedSurfaceSideInset: 0

    readonly property real sharedSurfaceRadius:
        settings.concentricRadius(
            sharedSurfaceParentRadius,
            sharedSurfaceSideInset,
            width,
            height
        )

    // Controlled by Island.qml later.
    property bool active: false

    implicitWidth: settings.weatherPopupWidth
    implicitHeight: settings.weatherPopupHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // WEATHER STATE (owned by WeatherManager)
    // =================================

    // The popup only renders; fetching, parsing and caching are in
    // components/services/WeatherManager.qml.
    required property var manager

    readonly property string status: manager.status
    // idle, loading, ready, error

    readonly property string errorMessage: manager.errorMessage
    readonly property string locationLabel: manager.locationLabel

    readonly property var currentWeather: manager.currentWeather
    readonly property var hourlyForecast: manager.hourlyForecast
    readonly property var dailyForecast: manager.dailyForecast

    // =================================
    // UNITS
    // =================================

    readonly property string temperatureUnit:
        settings.weatherTemperatureUnit === "fahrenheit"
        ? "°F" : "°C"

    readonly property string windUnit:
        settings.weatherWindSpeedUnit === "ms"
        ? "m/s"
        : settings.weatherWindSpeedUnit === "mph"
          ? "mph"
          : settings.weatherWindSpeedUnit === "kn"
            ? "kn"
            : "km/h"

    // =================================
    // HELPERS
    // =================================

    function weatherIcon(code, isDay) {
        return settings.weatherIconForCode(
            Number(code),
            Boolean(isDay)
        )
    }

    function formatTemperature(value) {
        return Math.round(Number(value)) + temperatureUnit
    }

    // =================================
    // REFRESH
    // =================================

    function refreshWeather(forceRefresh) {
        manager.refresh(forceRefresh)
    }

    // A changed location or unit invalidates the cached forecast.
    Connections {
        target: root.manager

        function onRequestKeyChanged() {
            if (root.active)
                root.refreshWeather(false)
        }
    }

    // =================================
    // FETCH WHEN OPENED
    // =================================

    onActiveChanged: {
        if (active)
            refreshWeather(false)
    }

    Component.onCompleted: {
        if (active)
            refreshWeather(false)
    }

    // =================================
    // MAIN SURFACE
    // =================================

    Rectangle {     
        anchors.fill: parent

        radius: root.sharedSurfaceRadius

        color: root.settings.popupColors.weather.surface 

        border.width:
            root.settings.surfaceOutlineEnabled
            ? root.settings.surfaceOutlineWidth
            : 0

        border.color: root.settings.popupColors.common.outline
    }

    // =================================
    // WEATHER CONTENT MOTION
    // =================================

    MotionReveal {
        id: weatherContentReveal

        anchors.fill: parent

        settings: root.settings
        active: root.active
        profile: "popup"

    // =================================
    // LOADING STATE
    // =================================

    Text {
        anchors.centerIn: parent

        visible: root.status === "loading"

        text: "Loading weather forecast..."

        color: root.settings.popupColors.weather.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 13
    }

    // =================================
    // ERROR STATE
    // =================================

    Column {
        anchors.centerIn: parent

        width: parent.width
            - root.settings.weatherContentPadding * 2
        spacing: 12

        visible: root.status === "error"

        Text {
            width: parent.width
            anchors.horizontalCenter: parent.horizontalCenter

            text: root.errorMessage

            color: root.settings.popupColors.weather.text

            font.family: root.settings.fontFamily
            font.pixelSize: 13

            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter

            text: "Retry"

            color: root.settings.popupColors.weather.accent
            font.pixelSize: 12
            font.weight: Font.Medium

            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }

            TapHandler {
                onTapped: root.refreshWeather(true)
            }
        }
    }

    // =================================
    // WEATHER CONTENT
    // =================================

    Column {
        id: weatherContent

        anchors.fill: parent
        anchors.margins: root.settings.weatherContentPadding

        spacing: 6

        visible: root.status === "ready"

        // HEADER
        Item {
            width: parent.width
            height: 26

            Text {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter

                text: root.locationLabel

                color: root.settings.popupColors.weather.text

                font.family: root.settings.fontFamily
                font.pixelSize: 13
                font.weight: Font.Medium
            }

            Item {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                width: 26
                height: 26

                Image {
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: root.settings.inputIconSource("refresh")
                    sourceSize: Qt.size(32, 32)
                    fillMode: Image.PreserveAspectFit
                }

                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }

                TapHandler {
                    onTapped: root.refreshWeather(true)
                }
            }
        }

        // CURRENT CONDITIONS
        Rectangle {
            width: parent.width
            height: 112

            radius: 10

            color: root.settings.popupColors.weather.conditionCard

            Column {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 5

                Row {
                    width: parent.width
                    height: 60

                    Column {
                        width: parent.width - 68
                        spacing: 0

                        Text {
                            text: root.formatTemperature(
                                root.currentWeather.temperature_2m
                            )

                            color: root.settings.popupColors.weather.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: 32
                            font.weight: Font.Medium
                        }

                        Text {
                            text: root.settings.weatherDescription(
                                root.currentWeather.weather_code
                            )

                            color: root.settings.popupColors.weather.secondaryText

                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    AdaptiveIcon {
                        settings: root.settings

                        width: 52
                        height: 52

                        tintColor:
                            root.settings.popupColors.weather.icon

                        source: root.weatherIcon(
                            root.currentWeather.weather_code,
                            root.currentWeather.is_day === 1
                        )

                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }
                }

                Row {
                    width: parent.width
                    spacing: 8

                    Text {
                        text: "Feels "
                            + root.formatTemperature(
                                root.currentWeather.apparent_temperature
                            )

                        color: root.settings.popupColors.weather.secondaryText
                        font.pixelSize: 9
                    }

                    Text {
                        text: "Humidity "
                            + root.currentWeather.relative_humidity_2m
                            + "%"

                        color: root.settings.popupColors.weather.secondaryText
                        font.pixelSize: 9
                    }

                    Text {
                        text: "Wind "
                            + Math.round(
                                root.currentWeather.wind_speed_10m
                            )
                            + " " + root.windUnit

                        color: root.settings.popupColors.weather.secondaryText
                        font.pixelSize: 9
                    }
                }
            }
        }

        // HOURLY TITLE
        Text {
            width: parent.width
            height: 18

            text: "Hourly forecast"

            color: root.settings.popupColors.weather.text

            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        // HOURLY FORECAST
        Row {
            id: hourlyRow

            width: parent.width
            height: 62
            spacing: 0

            Repeater {
                model: root.hourlyForecast

                delegate: Column {
                    required property var modelData

                    width: hourlyRow.width
                           / Math.max(1, root.hourlyForecast.length)

                    spacing: 3

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter

                        text: modelData.time

                        color: root.settings.popupColors.weather.secondaryText
                        font.pixelSize: 9
                    }

                    AdaptiveIcon {
                        settings: root.settings

                        width: 52
                        height: 52

                        tintColor:
                            root.settings.popupColors.weather.icon

                        source: root.weatherIcon(
                            root.currentWeather.weather_code,
                            root.currentWeather.is_day === 1
                        )

                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }

                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter

                        text: root.formatTemperature(
                            modelData.temperature
                        )

                        color: root.settings.popupColors.weather.text

                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // DAILY TITLE
        Text {
            width: parent.width
            height: 18

            text: settings.weatherForecastDays + "-day forecast"

            color: root.settings.popupColors.weather.text

            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        // DAILY FORECAST
        Column {
            id: dailyList

            width: parent.width
            spacing: 1

            Repeater {
                model: root.dailyForecast

                delegate: Row {
                    required property var modelData

                    width: dailyList.width
                    height: 24

                    Text {
                        width: parent.width * 0.32

                        anchors.verticalCenter: parent.verticalCenter

                        text: modelData.day

                        color: root.settings.popupColors.weather.text
                        font.pixelSize: 10
                    }

                    AdaptiveIcon {
                        settings: root.settings

                        width: 52
                        height: 52

                        tintColor:
                            root.settings.popupColors.weather.icon

                        source: root.weatherIcon(
                            root.currentWeather.weather_code,
                            root.currentWeather.is_day === 1
                        )

                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }

                    Item {
                        width: parent.width * 0.12
                        height: 1
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter

                        text: root.formatTemperature(
                            modelData.maximum
                        )

                        color: root.settings.popupColors.weather.text

                        font.pixelSize: 10
                        font.weight: Font.Medium
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter

                        text: " / "
                            + root.formatTemperature(
                                modelData.minimum
                            )

                        color: root.settings.popupColors.weather.secondaryText
                        font.pixelSize: 10
                    }
                }
            }
        }

        // ATTRIBUTION
        Text {
            width: parent.width
            height: 12

            text: root.settings.weatherAttribution

            color: root.settings.popupColors.weather.secondaryText

            font.pixelSize: 8
        }
    }
}
}
