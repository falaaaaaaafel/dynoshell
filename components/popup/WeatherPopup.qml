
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
    // WEATHER STATE
    // =================================

    property string status: "idle"
    // idle, loading, ready, error

    property string errorMessage: ""
    property string locationLabel: settings.weatherLocationName

    property var currentWeather: ({})
    property var hourlyForecast: []
    property var dailyForecast: []

    property real latitude: 0
    property real longitude: 0

    property double lastUpdatedAt: 0

    property var geocodingRequest: null
    property var forecastRequest: null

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

    function formatHour(value) {
        return String(value).split("T")[1].slice(0, 5)
    }

    function formatDay(value) {
        const date = new Date(value + "T12:00:00")

        return Qt.locale(settings.calendarLocaleName)
            .toString(date, "ddd")
    }

    function isDayAt(hourTime, dailyData) {
        const dateKey = hourTime.slice(0, 10)
        const index = dailyData.time.indexOf(dateKey)

        if (index < 0)
            return true

        return hourTime >= dailyData.sunrise[index]
            && hourTime < dailyData.sunset[index]
    }

    // =================================
    // CACHE AND REFRESH
    // =================================

    function refreshWeather(forceRefresh) {
        if (status === "loading")
            return

        const cacheDuration =
            settings.weatherCacheMinutes * 60 * 1000

        const cacheValid =
            status === "ready"
            && lastUpdatedAt > 0
            && Date.now() - lastUpdatedAt < cacheDuration

        if (!forceRefresh && cacheValid)
            return

        if (
            !forceRefresh
            && status === "ready"
            && !settings.weatherAutoRefresh
        ) {
            return
        }

        status = "loading"
        errorMessage = ""

        requestLocation()
    }

    // =================================
    // GEOCODING REQUEST
    // =================================

    function requestLocation() {
        const locationName =
            settings.weatherLocationName
                .split(",")[0]
                .trim()

        const url =
            "https://geocoding-api.open-meteo.com/v1/search"
            + "?name=" + encodeURIComponent(locationName)
            + "&count=5"
            + "&language=en"
            + "&format=json"
            + "&countryCode="
            + encodeURIComponent(settings.weatherCountryCode)

        const request = new XMLHttpRequest()

        geocodingRequest = request

        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE)
                return

            if (request.status < 200 || request.status >= 300) {
                root.showError(
                    request.status === 0
                    ? "Network connection failed."
                    : "Unable to find the location."
                )
                return
            }

            try {
                const data = JSON.parse(request.responseText)
                const results = data.results || []

                if (results.length === 0) {
                    root.showError("Location not found.")
                    return
                }

                const place = results[0]

                root.latitude = Number(place.latitude)
                root.longitude = Number(place.longitude)

                root.locationLabel =
                    place.name
                    + ", "
                    + (place.admin1 || place.country || "")

                root.requestForecast()

            } catch (error) {
                root.showError("Invalid location response.")
                console.warn("[Weather] Geocoding:", error)
            }
        }

        request.open("GET", url, true)
        request.send()
    }

    // =================================
    // FORECAST REQUEST
    // =================================

    function requestForecast() {
        const currentVariables =
            "temperature_2m,"
            + "relative_humidity_2m,"
            + "apparent_temperature,"
            + "weather_code,"
            + "wind_speed_10m,"
            + "is_day"

        const hourlyVariables =
            "temperature_2m,"
            + "precipitation_probability,"
            + "weather_code"

        const dailyVariables =
            "weather_code,"
            + "temperature_2m_max,"
            + "temperature_2m_min,"
            + "sunrise,"
            + "sunset"

        const url =
            "https://api.open-meteo.com/v1/forecast"
            + "?latitude=" + latitude
            + "&longitude=" + longitude
            + "&current=" + currentVariables
            + "&hourly=" + hourlyVariables
            + "&daily=" + dailyVariables
            + "&temperature_unit="
            + encodeURIComponent(settings.weatherTemperatureUnit)
            + "&wind_speed_unit="
            + encodeURIComponent(settings.weatherWindSpeedUnit)
            + "&timezone=auto"
            + "&forecast_days="
            + Math.max(1, Math.min(7, settings.weatherForecastDays))

        const request = new XMLHttpRequest()

        forecastRequest = request

        request.onreadystatechange = function() {
            if (request.readyState !== XMLHttpRequest.DONE)
                return

            if (request.status < 200 || request.status >= 300) {
                root.showError(
                    request.status === 0
                    ? "Network connection failed."
                    : "Unable to load weather forecast."
                )
                return
            }

            try {
                const data = JSON.parse(request.responseText)
                root.processForecast(data)

            } catch (error) {
                root.showError("Invalid weather response.")
                console.warn("[Weather] Forecast:", error)
            }
        }

        request.open("GET", url, true)
        request.send()
    }

    // =================================
    // PROCESS FORECAST DATA
    // =================================

    function processForecast(data) {
        if (!data.current || !data.hourly || !data.daily) {
            showError("Weather data is incomplete.")
            return
        }

        currentWeather = data.current

        const hourly = data.hourly
        const daily = data.daily

        const currentHour =
            String(data.current.time).slice(0, 13)

        let startIndex = hourly.time.findIndex(
            time => String(time).slice(0, 13) >= currentHour
        )

        if (startIndex < 0)
            startIndex = 0

        const nextHours = []

        const hourlyCount = Math.min(
            settings.weatherHourlyItems,
            hourly.time.length - startIndex
        )

        for (
            let i = startIndex;
            i < startIndex + hourlyCount;
            i++
        ) {
            const time = String(hourly.time[i])

            nextHours.push({
                time: formatHour(time),
                temperature: hourly.temperature_2m[i],
                precipitation: hourly.precipitation_probability[i],
                code: hourly.weather_code[i],
                isDay: isDayAt(time, daily)
            })
        }

        hourlyForecast = nextHours

        const nextDays = []

        const dailyCount = Math.min(
            settings.weatherForecastDays,
            daily.time.length
        )

        for (let i = 0; i < dailyCount; i++) {
            nextDays.push({
                day: formatDay(daily.time[i]),
                date: daily.time[i],
                code: daily.weather_code[i],
                maximum: daily.temperature_2m_max[i],
                minimum: daily.temperature_2m_min[i]
            })
        }

        dailyForecast = nextDays

        lastUpdatedAt = Date.now()
        status = "ready"

        console.log("[Weather] Forecast updated:", locationLabel)
    }

    // =================================
    // ERROR HANDLING
    // =================================

    function showError(message) {
        errorMessage = message
        status = "error"

        console.warn("[Weather]", message)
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
