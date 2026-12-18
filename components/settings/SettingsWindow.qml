import QtQuick
import "../layout"
import "."
import "../theme/PaletteCatalog.js" as PaletteCatalog
import "../theme"
import "../data/OsLogoCatalog.js" as OsLogoCatalog
import "../popup"
import "pages"

Item {
    id: root

    required property var settings
    required property var preferences

    // Optional: detected external programs (CapabilityManager).
    property var capabilities: null

    // Configuration page (reset, export / import, profiles).
    property var configManager: null
    property var keybindingsManager: null
    property var notificationManager: null
    property string appVersion: ""
    property string configDirectory: ""

    signal closeRequested()
    signal importRequested()

    property string currentPage: "general"

    onCurrentPageChanged: {
        pageFlick.contentY = 0
    }

    readonly property var pages: [
        { id: "general", label: "General", icon: "general" },
        { id: "appearance", label: "Appearance", icon: "appearance" },
        { id: "idle", label: "Idle & Layout", icon: "layout" },
        { id: "animation", label: "Animation", icon: "animation" },
        { id: "popups", label: "Popups", icon: "popups" },
        { id: "shadow", label: "Shadows", icon: "shadow" },
        { id: "keybindings", label: "Keybindings", icon: "keybindings" },
        { id: "config", label: "Configuration", icon: "general" },
        { id: "about", label: "About", icon: "about" }
    ]
    readonly property real innerInset:
    root.settings.settingsWindowInset

    readonly property real mainSurfaceX:
        innerInset
        + root.settings.settingsSidebarWidth
        + root.settings.settingsWindowGap

    readonly property real mainContentX:
        mainSurfaceX
        + root.settings.settingsPageInset
    // =================================
    // BACKDROP
    // =================================

    Rectangle {
        anchors.fill: parent
        color: "#99000000"
    }

    MouseArea {
        anchors.fill: parent

        onClicked:
            root.closeRequested()
    }
    
    //Global Shadow
    GlobalShadow {
        anchors.fill: card

        shadowSettings:
            root.settings.shadowSettings

        cornerRadius:
            card.radius
    }
    // =================================
    // SETTINGS WINDOW
    // =================================

    GlobalShadow {
        anchors.fill: card

        z: 0

        shadowSettings:
            root.settings.shadowSettings

        cornerRadius:
            card.radius
    }

    Rectangle {
    id: card

    width:
        Math.min(
            920,
            Math.max(320, root.width - 48)
        )

    height:
        Math.min(
            660,
            Math.max(420, root.height - 48)
        )

    anchors.centerIn: parent

    radius:
        root.settings.settingsWindowRadius

    color:
        root.settings.popupColors.common.surfaceContainer
        
        Rectangle {
        id: mainSurface

        x: root.mainSurfaceX
        y: root.innerInset

        width:
            card.width
            - root.mainSurfaceX
            - root.innerInset

        height:
            card.height
            - root.innerInset * 2

        radius: root.settings.concentricRadius(
            card.radius,
            root.innerInset,
            width,
            height
        )

        color:
            root.settings.popupColors.common.surface
    }
        MouseArea {
            anchors.fill: parent
            onClicked: {}
        }

        // =================================
        // SIDEBAR BACKGROUND
        // =================================

        Rectangle {
            id: sidebarSurface

            x: root.innerInset
            y: root.innerInset

            width: root.settings.settingsSidebarWidth
            height: card.height - root.innerInset * 2

            radius: root.settings.concentricRadius(
                card.radius,
                root.innerInset,
                width,
                height
            )

            color:
                root.settings.popupColors.common.surfaceContainerHigh
        }

        // =================================
        // SIDEBAR TITLE
        // =================================

        Text {
            textFormat: Text.PlainText
            x: root.innerInset + 14
            y: 25

            text: "DynoShell"

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: 16
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            x: root.innerInset + 14
            y: 49

            text: "System Settings"

            color: root.settings.popupColors.common.secondaryText

            font.pixelSize: 10
        }

        // =================================
        // NAVIGATION
        // =================================

        Column {
            x: root.innerInset + 12
            y: 96
            width: root.settings.settingsSidebarWidth - 24

            spacing: 6

            Repeater {
                model: root.pages

                delegate: Rectangle {
                    required property var modelData

                    width: parent.width
                    height: 40

                    radius: 11

                    color:
                        root.currentPage === modelData.id
                        ? root.settings.popupColors.common.accentContainer
                        : "transparent"

                    Row {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        spacing: 12

                        AdaptiveIcon {
                            width: 18
                            height: 18

                            anchors.verticalCenter: parent.verticalCenter

                            settings: root.settings

                            source:
                                root.settings.settingsIconSource(modelData.icon)

                            tintColor:
                                root.settings.popupColors.common.text

                            tintEnabled: true
                        }

                        Text {
                            textFormat: Text.PlainText
                            anchors.verticalCenter: parent.verticalCenter

                            text: modelData.label

                            color: root.settings.popupColors.common.text

                            font.family: root.settings.fontFamily
                            font.pixelSize: 11
                        }
                    }

                    MouseArea {
                        anchors.fill: parent

                        cursorShape: Qt.PointingHandCursor

                        onClicked:
                            root.currentPage = modelData.id
                    }
                }
            }
        }

        // =================================
        // MAIN HEADER
        // =================================

        Text {
            textFormat: Text.PlainText
            x: root.mainContentX
            y: 25

            text: "Settings"

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: 23
            font.weight: Font.DemiBold
        }

        Text {
            textFormat: Text.PlainText
            x: root.mainContentX
            y: 56

            text: "Customize your DynoShell experience."

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: 10
        }

        // =================================
        // CLOSE BUTTON
        // =================================

        Rectangle {
            width: 34
            height: 34

            radius: 17

            x:
                mainSurface.x
                + mainSurface.width
                - root.settings.settingsPageInset
                - width

            y: root.innerInset + 8

            color:
                closeHover.hovered
                ? root.settings.popupColors.common.hover
                : "transparent"

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                anchors.centerIn: parent

                text: "×"

                color: root.settings.popupColors.common.text
                font.pixelSize: 22
            }

            HoverHandler {
                id: closeHover
            }

            MouseArea {
                anchors.fill: parent

                cursorShape: Qt.PointingHandCursor

                onClicked:
                    root.closeRequested()
            }
        }

        // =================================
        // PAGE VIEWPORT
        // =================================

        Flickable {
            id: pageFlick

            x: root.mainContentX
            y: 96

            width:
                mainSurface.width
                - root.settings.settingsPageInset * 2

            height:
                mainSurface.height
                - (y - mainSurface.y)
                - root.settings.settingsPageInset

            clip: true

            contentWidth: width
            contentHeight: pageLoader.height

            boundsBehavior: Flickable.StopAtBounds

            Loader {
                id: pageLoader

                width: pageFlick.width

                height:
                    item
                    ? item.implicitHeight
                    : 0

                sourceComponent:
                    root.currentPage === "general"
                    ? generalPage

                    : root.currentPage === "appearance"
                    ? appearancePage

                    : root.currentPage === "idle"
                    ? idlePage

                    : root.currentPage === "animation"
                    ? animationPage

                    : root.currentPage === "popups"
                    ? popupPage

                    : root.currentPage === "shadow"
                    ? shadowPage

                    : root.currentPage === "keybindings"
                    ? keybindingsPage

                    : root.currentPage === "config"
                    ? configPage

                    : aboutPage
            }
        }

        // =================================
        // SETTINGS PAGE EDGE FADE
        // =================================

        EdgeFade {
            anchors.fill: pageFlick

            targetView: pageFlick

            surfaceColor:
                root.settings.popupColors.common.surface

            fadeSize: 32
            strength: 0.92

            z: 30
        }
    }

    // =================================
    // GENERAL PAGE
    // =================================

    Component {
        id: generalPage

        Column {
            width: pageFlick.width
            spacing: 18

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "General"
                color: root.settings.popupColors.common.text
                font.pixelSize: 20
                font.weight: Font.Medium
            }

            SettingsSlider {
                settings: root.settings

                title: "Island top offset"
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
    }

    // =================================
    // APPEARANCE PAGE
    // =================================

    Component {
        id: appearancePage

        Column {
            width: pageFlick.width
            spacing: 18

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Appearance"
                color: root.settings.popupColors.common.text
                font.pixelSize: 20
                font.weight: Font.Medium
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Appearance mode"
                color: root.settings.popupColors.common.text
                font.pixelSize: 12
            }

            Flow {
                width: parent.width
                spacing: 8

                Repeater {
                    model: ["dark", "light"]

                    delegate: Rectangle {
                        width: 130
                        height: 42

                        radius: 12

                        color:
                            root.preferences.appearanceMode === modelData
                            ? root.settings.popupColors.common.accentContainer
                            : root.settings.popupColors.common.surfaceContainerHigh

                        Text {
                            textFormat: Text.PlainText
                            font.family: root.settings.fontFamily
                            anchors.centerIn: parent

                            text:
                                modelData === "dark"
                                ? "Dark"
                                : "Light"

                            color: root.settings.popupColors.common.text
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent

                            onClicked:
                                root.preferences.appearanceMode = modelData
                        }
                    }
                }
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Accent theme"
                color: root.settings.popupColors.common.text
                font.pixelSize: 12
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Operating System Logo"

                color: root.settings.popupColors.common.text
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                width: parent.width

                text: "Choose the operating system identity displayed on the DynoShell island."

                color: root.settings.popupColors.common.secondaryText
                font.pixelSize: 10
                wrapMode: Text.WordWrap
            }

            Flow {
                width: parent.width
                spacing: 10

                Repeater {
                    model: OsLogoCatalog.entries

                    delegate: Rectangle {
                        required property var modelData

                        width: 116
                        height: 92

                        radius: 12

                        color:
                            OsLogoCatalog.canonicalId(root.preferences.osLogoId) === modelData.id
                            ? root.settings.popupColors.common.accentContainer
                            : root.settings.popupColors.common.surfaceContainerHigh

                        border.width:
                            OsLogoCatalog.canonicalId(root.preferences.osLogoId) === modelData.id ? 1 : 0

                        border.color:
                            root.settings.popupColors.common.accent

                        AdaptiveIcon {
                            anchors.top: parent.top
                            anchors.topMargin: 8
                            anchors.horizontalCenter: parent.horizontalCenter

                            settings: root.settings
                            tintColor: root.settings.popupColors.common.text

                            width: 34
                            height: 34

                            source:
                                root.settings.osLogoSourceFor(modelData.id)
                        }

                        Text {
                            textFormat: Text.PlainText
                            font.family: root.settings.fontFamily
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 8

                            anchors.horizontalCenter: parent.horizontalCenter

                            width: parent.width - 8

                            text: modelData.label

                            horizontalAlignment: Text.AlignHCenter

                            color: root.settings.popupColors.common.text

                            font.pixelSize: 9
                            elide: Text.ElideRight
                        }

                        MouseArea {
                            anchors.fill: parent

                            cursorShape: Qt.PointingHandCursor

                            onClicked:
                                root.preferences.osLogoId = modelData.id
                        }
                    }
                }
            }

            Flow {
                width: parent.width
                spacing: 10

                Repeater {
                    model: PaletteCatalog.getThemeList()

                    delegate: Rectangle {
                        required property var modelData

                        width: 174
                        height: 54

                        radius: 13

                        color:
                            root.preferences.accentThemeId === modelData.id
                            ? root.settings.popupColors.common.accentContainer
                            : root.settings.popupColors.common.surfaceContainerHigh

                        Row {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            spacing: 10

                            Rectangle {
                                width: 22
                                height: 22

                                radius: 11

                                anchors.verticalCenter: parent.verticalCenter

                                color:
                                    PaletteCatalog.getPalette(
                                        modelData.id,
                                        root.preferences.appearanceMode
                                    ).primary
                            }

                            Text {
                                textFormat: Text.PlainText
                                font.family: root.settings.fontFamily
                                anchors.verticalCenter: parent.verticalCenter

                                text: modelData.label

                                color: root.settings.popupColors.common.text
                                font.pixelSize: 11
                            }
                        }

                        MouseArea {
                            anchors.fill: parent

                            onClicked:
                                root.preferences.accentThemeId = modelData.id
                        }
                    }
                }
            }
        }
    }

    // =================================
    // IDLE & LAYOUT PAGE
    // =================================

    Component {
        id: idlePage

        Column {
            width: pageFlick.width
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
    }

    // =================================
    // ANIMATION PAGE
    // =================================

    Component {
        id: animationPage

        Column {
            width: pageFlick.width
            spacing: 18

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Animation"
                color: root.settings.popupColors.common.text
                font.pixelSize: 20
                font.weight: Font.Medium
            }

            SettingsToggle {
                settings: root.settings
                title: "Enable animations"
                description: "Enable animated transitions throughout the shell."

                value: root.preferences.animationsEnabled

                onValueEdited: value =>
                    root.preferences.animationsEnabled = value
            }

            SettingsToggle {
                settings: root.settings
                title: "Reduced motion"
                description: "Minimize animated movement."

                value: root.preferences.reducedMotion

                onValueEdited: value =>
                    root.preferences.reducedMotion = value
            }

            SettingsToggle {
                settings: root.settings
                title: "Low resource mode"
                description: "Reduce visual effects and animation workload."

                value: root.preferences.lowResourceMode

                onValueEdited: value =>
                    root.preferences.lowResourceMode = value
            }

            SettingsSlider {
                settings: root.settings

                title: "Animation speed"

                value: root.preferences.motionSpeed

                minimum: 0.5
                maximum: 2.0
                stepSize: 0.05
                decimals: 2
                unit: "×"

                onValueEdited: value =>
                    root.preferences.motionSpeed = value
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Motion preset"
                color: root.settings.popupColors.common.text
                font.pixelSize: 12
            }

            Flow {
                width: parent.width
                spacing: 8

                Repeater {
                    model: [
                        { id: "snappy", label: "Snappy" },
                        { id: "smooth", label: "Smooth" },
                        { id: "gentle-spring", label: "Gentle spring" }
                    ]

                    delegate: Rectangle {
                        required property var modelData

                        width: 125
                        height: 40

                        radius: 12

                        color:
                            root.preferences.motionPreset === modelData.id
                            ? root.settings.popupColors.common.accentContainer
                            : root.settings.popupColors.common.surfaceContainerHigh

                        Text {
                            textFormat: Text.PlainText
                            font.family: root.settings.fontFamily
                            anchors.centerIn: parent

                            text: modelData.label

                            color: root.settings.popupColors.common.text
                            font.pixelSize: 10
                        }

                        MouseArea {
                            anchors.fill: parent

                            onClicked:
                                root.preferences.motionPreset = modelData.id
                        }
                    }
                }
            }
        }
    }

    // =================================
    // POPUP PAGE
    // =================================

    Component {
        id: popupPage

        Column {
            width: pageFlick.width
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
    }

    // =================================
    // SHADOW PAGE
    // =================================

    Component {
        id: shadowPage

        Column {
            width: pageFlick.width
            spacing: 18

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Global Shadows"

                color:
                    root.settings.popupColors.common.text

                font.pixelSize: 20
                font.weight: Font.Medium
            }

            SettingsToggle {
                settings: root.settings

                title: "Enable shadows"

                description:
                    "Control shadows across all shared surfaces."

                value:
                    root.preferences.shadowEnabled

                onValueEdited: value =>
                    root.preferences.shadowEnabled = value
            }

            SettingsSlider {
                settings: root.settings

                title: "Opacity"

                value:
                    root.preferences.shadowOpacity

                minimum: 0
                maximum: 1
                stepSize: 0.01
                decimals: 2

                onValueEdited: value =>
                    root.preferences.shadowOpacity = value
            }

            SettingsSlider {
                settings: root.settings

                title: "Blur"

                value:
                    root.preferences.shadowBlur

                minimum: 0
                maximum: 48
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.shadowBlur = value
            }

            SettingsSlider {
                settings: root.settings

                title: "Spread"

                value:
                    root.preferences.shadowSpread

                minimum: 0
                maximum: 16
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.shadowSpread = value
            }

            SettingsSlider {
                settings: root.settings

                title: "Horizontal offset"

                value:
                    root.preferences.shadowOffsetX

                minimum: -24
                maximum: 24
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.shadowOffsetX = value
            }

            SettingsSlider {
                settings: root.settings

                title: "Vertical offset"

                value:
                    root.preferences.shadowOffsetY

                minimum: -24
                maximum: 24
                stepSize: 1
                unit: " px"

                onValueEdited: value =>
                    root.preferences.shadowOffsetY = value
            }
        }
    }

    // =================================
    // ABOUT PAGE
    // =================================

    Component {
        id: keybindingsPage

        KeybindingsPage {
            settings: root.settings
            keybindingsManager: root.keybindingsManager
            configDirectory: root.configDirectory
        }
    }

    Component {
        id: configPage

        ConfigPage {
            settings: root.settings
            configManager: root.configManager
            configDirectory: root.configDirectory

            onImportRequested: root.importRequested()
        }
    }

    Component {
        id: aboutPage

        Column {
            width: pageFlick.width
            spacing: 12

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "About"
                color: root.settings.popupColors.common.text
                font.pixelSize: 20
                font.weight: Font.Medium
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: root.appVersion !== ""
                    ? "DynoShell " + root.appVersion
                    : "DynoShell"
                color: root.settings.popupColors.common.text
                font.pixelSize: 13
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                width: parent.width

                text: "A modular Quickshell desktop shell for Hyprland, built around a centralized geometry, appearance and motion system."

                color: root.settings.popupColors.common.secondaryText
                font.pixelSize: 11
                wrapMode: Text.WordWrap
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Preferences are stored in ~/.config/dynoshell/settings.json."

                color: root.settings.popupColors.common.secondaryText
                font.pixelSize: 10
            }

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                visible: root.capabilities !== null && root.capabilities.ready

                text: root.capabilities && root.capabilities.missing.length === 0
                    ? "All optional tools were found."
                    : "Optional tools not found:"

                color: root.settings.popupColors.common.text
                font.pixelSize: 12
                topPadding: 6
            }

            Repeater {
                model: root.capabilities ? root.capabilities.missing : []

                delegate: Text {
                    font.family: root.settings.fontFamily
                    required property var modelData

                    width: pageFlick.width

                    text: modelData.name + " — " + modelData.feature

                    color: root.settings.popupColors.common.secondaryText
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }
        }
    }
}