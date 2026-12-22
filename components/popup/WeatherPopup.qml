
import QtQuick
import QtQml
import QtQuick.Effects
import "../layout"
import "../animations/containers"
import "../theme/Oklch.js" as Oklch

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

    // A reading in Celsius, whichever unit the forecast is in.
    function celsius(value) {
        return root.settings.weatherTemperatureUnit === "fahrenheit"
            ? (Number(value) - 32) * 5 / 9
            : Number(value)
    }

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

    // Shared scale for the daily range bars.
    readonly property real weekMinimum:
        dailyForecast.reduce(
            (low, day) => Math.min(low, Number(day.minimum)),
            Infinity
        )

    readonly property real weekMaximum:
        dailyForecast.reduce(
            (high, day) => Math.max(high, Number(day.maximum)),
            -Infinity
        )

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
    // LOADING AND ERROR STATES (R56)
    // =================================

    // A coloured card with the cloud, what is happening and, after an error,
    // the way out.
    Column {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: root.settings.weatherContentPadding
        anchors.verticalCenter: parent.verticalCenter

        spacing: 12

        visible: root.status === "loading" || root.status === "error"

        PopupHero {
            id: stateHero

            width: parent.width
            height: 188

            accent: root.settings.popupColors.weather.accent
            radius: Math.max(10, root.sharedSurfaceRadius - root.settings.weatherContentPadding)

            Column {
                anchors.centerIn: parent
                width: parent.width - 32
                spacing: 6

                AdaptiveIcon {
                    settings: root.settings
                    tintColor: stateHero.ink
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 46
                    height: 46
                    source: root.weatherIcon(3, true)
                }

                Text {
                    textFormat: Text.PlainText
                    width: parent.width

                    text: root.status === "loading" ? "Loading the forecast" : "Weather unavailable"

                    color: stateHero.ink

                    font.family: root.settings.fontFamily
                    font.pixelSize: 16
                    font.weight: Font.DemiBold

                    horizontalAlignment: Text.AlignHCenter
                }

                Text {
                    textFormat: Text.PlainText
                    width: parent.width

                    text: root.status === "loading" ? (root.locationLabel || "Your location") : root.errorMessage

                    color: stateHero.inkSoft

                    font.family: root.settings.fontFamily
                    font.pixelSize: 12

                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                }

                Item { width: 1; height: 2 }

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter

                    visible: root.status === "error"
                    width: retryRow.implicitWidth + 28
                    height: 32
                    radius: height / 2

                    color: stateHero.chip
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, retryHover.hovered ? 0.5 : 0.28)
                    scale: retryTap.pressed ? 0.96 : 1
                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                    Row {
                        id: retryRow
                        anchors.centerIn: parent
                        spacing: 6

                        AdaptiveIcon {
                            settings: root.settings
                            tintColor: stateHero.ink
                            anchors.verticalCenter: parent.verticalCenter
                            width: 14
                            height: 14
                            source: root.settings.inputIconSource("refresh")
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.verticalCenter: parent.verticalCenter

                            text: "Try again"

                            color: stateHero.ink

                            font.family: root.settings.fontFamily
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                        }
                    }

                    HoverHandler {
                        id: retryHover
                        cursorShape: Qt.PointingHandCursor
                    }

                    TapHandler {
                        id: retryTap
                        onTapped: root.refreshWeather(true)
                    }
                }
            }
        }

        // What to check, in words.
        Text {
            width: parent.width
            visible: root.status === "error"
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap

            text: "Check that you are online, or set your location in Settings."

            color: root.settings.popupColors.weather.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: 12
            horizontalAlignment: Text.AlignHCenter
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
                textFormat: Text.PlainText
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

                AdaptiveIcon {
                    settings: root.settings
                    tintColor: root.settings.popupColors.weather.text
                    anchors.centerIn: parent
                    width: 16
                    height: 16
                    source: root.settings.inputIconSource("refresh")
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
            id: conditionCard

            width: parent.width
            height: 104

            radius: 14

            color: root.settings.popupColors.weather.conditionCard

            clip: true

            // Hero illustration, rounded by the same mask as the card.
            Image {
                id: heroImage

                anchors.fill: parent

                visible: false

                source: root.settings.weatherHeroSource(
                    root.currentWeather.weather_code,
                    root.currentWeather.is_day === 1
                )

                sourceSize: Qt.size(width * 2, height * 2)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }

            Item {
                id: heroMask

                anchors.fill: parent

                visible: false
                layer.enabled: true
                layer.smooth: true

                Rectangle {
                    anchors.fill: parent

                    radius: conditionCard.radius

                    antialiasing: true
                }
            }

            MultiEffect {
                anchors.fill: parent

                source: heroImage

                autoPaddingEnabled: false

                maskEnabled: true
                // Soft edge: the mask's anti-aliased alpha becomes coverage, not a hard cut.
                maskThresholdMin: 0.5
                maskSpreadAtMin: 1.0
                maskSource: heroMask
            }

            // Scrim: keeps the text readable on any illustration.
            Rectangle {
                anchors.fill: parent

                radius: conditionCard.radius

                gradient: Gradient {
                    orientation: Gradient.Horizontal

                    GradientStop { position: 0.0; color: "#99000000" }
                    GradientStop { position: 0.55; color: "#33000000" }
                    GradientStop { position: 1.0; color: "#00000000" }
                }
            }

            Rectangle {
                anchors.fill: parent

                radius: conditionCard.radius

                gradient: Gradient {
                    GradientStop { position: 0.45; color: "#00000000" }
                    GradientStop { position: 1.0; color: "#80000000" }
                }
            }

            Column {
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.verticalCenter: parent.verticalCenter

                spacing: 2

                Text {
                    textFormat: Text.PlainText
                    text: root.formatTemperature(
                        root.currentWeather.temperature_2m
                    )

                    color: "#FFFFFF"

                    font.family: root.settings.fontFamily
                    font.pixelSize: 34
                    font.weight: Font.Medium
                }

                Text {
                    textFormat: Text.PlainText
                    text: root.settings.weatherDescription(
                        root.currentWeather.weather_code
                    )

                    color: "#F2F2F2"

                    font.family: root.settings.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }

                Text {
                    textFormat: Text.PlainText
                    text:
                        "Feels " + root.formatTemperature(
                            root.currentWeather.apparent_temperature
                        )
                        + "  ·  " + root.currentWeather.relative_humidity_2m + "%"
                        + "  ·  " + Math.round(
                            root.currentWeather.wind_speed_10m
                        ) + " " + root.windUnit

                    color: "#E6E6E6"

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11
                }
            }
        }

        // HOURLY TITLE
        Text {
            textFormat: Text.PlainText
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
            height: 64

            Repeater {
                model: root.hourlyForecast

                delegate: Column {
                    required property var modelData

                    width: hourlyRow.width
                           / Math.max(1, root.hourlyForecast.length)

                    spacing: 4

                    Text {
                        textFormat: Text.PlainText
                        anchors.horizontalCenter: parent.horizontalCenter

                        text: modelData.time

                        color: root.settings.popupColors.weather.secondaryText
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                    }

                    AdaptiveIcon {
                        anchors.horizontalCenter: parent.horizontalCenter

                        settings: root.settings

                        width: 26
                        height: 26

                        tintColor:
                            root.settings.popupColors.weather.icon

                        source: root.weatherIcon(
                            modelData.code,
                            modelData.isDay
                        )

                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.horizontalCenter: parent.horizontalCenter

                        text: root.formatTemperature(
                            modelData.temperature
                        )

                        color: root.settings.popupColors.weather.text

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }
                }
            }
        }

        // DAILY TITLE
        Text {
            textFormat: Text.PlainText
            width: parent.width
            height: 18

            text: settings.weatherForecastDays + "-day forecast"

            color: root.settings.popupColors.weather.text

            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }

        // DAILY FORECAST
        // Columns: day | icon | low | range bar | high
        Column {
            id: dailyList

            width: parent.width
            spacing: 2

            Repeater {
                model: root.dailyForecast

                delegate: Item {
                    id: dayRow

                    required property var modelData

                    width: dailyList.width
                    height: 26

                    readonly property real span:
                        Math.max(1, root.weekMaximum - root.weekMinimum)

                    readonly property real startRatio:
                        (Number(modelData.minimum) - root.weekMinimum) / span

                    readonly property real endRatio:
                        (Number(modelData.maximum) - root.weekMinimum) / span

                    Text {
                        textFormat: Text.PlainText
                        x: 0
                        width: 64

                        anchors.verticalCenter: parent.verticalCenter

                        text: modelData.day

                        color: root.settings.popupColors.weather.text
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11

                        elide: Text.ElideRight
                    }

                    AdaptiveIcon {
                        x: 68

                        anchors.verticalCenter: parent.verticalCenter

                        settings: root.settings

                        width: 20
                        height: 20

                        tintColor:
                            root.settings.popupColors.weather.icon

                        source: root.weatherIcon(modelData.code, true)

                        fillMode: Image.PreserveAspectFit
                        asynchronous: true
                    }

                    Text {
                        textFormat: Text.PlainText
                        id: lowText

                        x: 96
                        width: 34

                        anchors.verticalCenter: parent.verticalCenter

                        text: root.formatTemperature(modelData.minimum)

                        horizontalAlignment: Text.AlignRight

                        color: root.settings.popupColors.weather.secondaryText
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        textFormat: Text.PlainText
                        id: highText

                        anchors.right: parent.right
                        width: 34

                        anchors.verticalCenter: parent.verticalCenter

                        text: root.formatTemperature(modelData.maximum)

                        horizontalAlignment: Text.AlignRight

                        color: root.settings.popupColors.weather.text
                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    Item {
                        id: rangeArea

                        x: lowText.x + lowText.width + 8
                        width: highText.x - 8 - x

                        anchors.verticalCenter: parent.verticalCenter
                        height: 5

                        Rectangle {
                            anchors.fill: parent

                            radius: height / 2

                            color:
                                root.settings.popupColors.common.surfaceContainerHigh
                        }

                        Rectangle {
                            x: parent.width * dayRow.startRatio

                            width:
                                Math.max(
                                    parent.height,
                                    parent.width
                                    * (dayRow.endRatio - dayRow.startRatio)
                                )

                            height: parent.height
                            radius: height / 2

                            // From the day's low to its high, each end in
                            // its temperature's colour.
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0; color: Oklch.heat(root.celsius(dayRow.modelData.minimum), root.settings.isDarkAppearance) }
                                GradientStop { position: 1; color: Oklch.heat(root.celsius(dayRow.modelData.maximum), root.settings.isDarkAppearance) }
                            }
                        }
                    }
                }
            }
        }

        // ATTRIBUTION
        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            width: parent.width
            height: 12

            text: root.settings.weatherAttribution

            color: root.settings.popupColors.weather.secondaryText

            font.pixelSize: 10
        }
    }
}
}
