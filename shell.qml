//@ pragma UseQApplication
//@ pragma IconTheme MacTahoe-blue
import Quickshell
import QtQuick
import Quickshell.Io
import "components/settings"
import "components"
import "components/services"
import Quickshell.Wayland
import "components/theme"
import "components/popup"
import "components/notifications"


PanelWindow {
    id: panel

    property bool settingsWindowOpen: false

    // Active popup state
    property string activePopup: ""

    focusable:
    activePopup === "input-keyboard"
    || activePopup === "spotlight"
    || island.wifiPasswordDialogOpen

    anchors {
        top: true
        left: true
        right: true
    }

    // Window includes space for the global shadow.
    implicitHeight: island.y + island.implicitHeight + appSettings.shadowBottomExtent

    color: "transparent"

    // Enable keyboard input only for Input & Keyboard popup.
    WlrLayershell.keyboardFocus:
        (
            activePopup === "input-keyboard"
            || activePopup === "spotlight"
            || island.wifiPasswordDialogOpen
        )
        ? WlrKeyboardFocus.Exclusive
        : WlrKeyboardFocus.None

    exclusionMode: ExclusionMode.Ignore

    // =================================
    // WINDOW INPUT MASK
    // =================================

    mask: Region {

        intersection: Intersection.Combine

        // =================================
        // SHARED SURFACE
        // =================================

        Region {
            id: surfaceMaskRegion

            item:
                island.popupSurfaceInputActive
                ? island.surfaceInputRegion
                : null

            intersection: Intersection.Combine
        }

        // =================================
        // IDLE INPUT
        // =================================

        Region {
            id: idleHoverMaskRegion

            item:
                !island.moduleOpen
                ? island.idleHoverInputRegion
                : null

            intersection: Intersection.Combine
        }

        // =================================
        // PILL MODULE INPUT
        // =================================

        Region {
            id: moduleHoverMaskRegion

            item:
                island.moduleOpen
                ? island.moduleHoverInputRegion
                : null

            intersection: Intersection.Combine
        }

        // =================================
        // SYSTEM TRAY INPUT
        // =================================

        Region {
            id: systemTrayMaskRegion

            item: !island.moduleOpen
                && island.systemTrayReady
                && island.systemTrayHasItems
                ? island.systemTrayInputRegion
                : null

            intersection: Intersection.Combine
        }

        // =================================
        // NOTIFICATION CENTRE INPUT
        // =================================

        Region {
            id: notificationCentreMaskRegion

            item:
                !island.moduleOpen
                && island.systemTrayReady
                && island.notificationCentreHasNotifications
                ? island.notificationCentreInputRegion
                : null

            intersection: Intersection.Combine
        }
    }

    // =================================
    // PERSISTENT USER PREFERENCES
    // =================================

    FileView {
        id: preferencesFile

        path:
            Quickshell.shellPath("settings.json")

        onAdapterUpdated:
            writeAdapter()

        onSaveFailed: error => {
            console.warn(
                "[Settings]",
                "Unable to save preferences:",
                error
            )
        }

        JsonAdapter {
            id: userPreferences

            property int schemaVersion: 1
            property string osLogoId: "cachyos"

            property string accentThemeId: "amber"
            property string appearanceMode: "dark"

            // =================================
            // GLOBAL SHADOW PREFERENCES
            // =================================

            property bool shadowEnabled: true
            property string shadowColor: "#000000"

            property real shadowOpacity: 0.28
            property real shadowBlur: 24
            property real shadowSpread: 0

            property real shadowOffsetX: 0
            property real shadowOffsetY: 8

            property int topOffset: 15
            property int idleWindowGap: 6

            property int dashboardPopupGap: 12
            property int spotlightPopupGap: 12

            property real hoverContentScale: 1.20
            property int hoverContentVerticalInset: 4
            property int dateSpacing: 0

            property bool animationsEnabled: true
            property bool reducedMotion: false
            property bool lowResourceMode: false

            property real motionSpeed: 1.15
            property string motionPreset: "snappy"

            // Weather (Settings > Popups). Neutral default location.
            property string weatherLocationName: "Jakarta, Indonesia"
            property string weatherCountryCode: "ID"
            property string weatherTemperatureUnit: "celsius"
            property string weatherWindSpeedUnit: "kmh"

            property int dashboardPopupWidth: 460
            property int dashboardPopupHeight: 440

            property int spotlightPopupWidth: 560
            property int spotlightPopupHeight: 500

            property bool spotlightPopupMatchModuleWidth: true
        }
    }

    // Central configuration
    IslandSettings {
        id: appSettings
        preferences: userPreferences
        colorManager: paletteManager
    }

    ColorManager {
        id: paletteManager

        themeId: appSettings.accentThemeId

        appearanceMode: appSettings.appearanceMode
    }

    // Main Island
    Island {
        id: island

        settings: appSettings
        systemInfoManager: systemInfoBackend
        systemActionsManager: systemActionsBackend
        commandManager: commandBackend
        applicationManager: applicationBackend
        dashboardPopupOpen: panel.activePopup === "dashboard"
        spotlightPopupOpen: panel.activePopup === "spotlight"
        powerManager: powerBackend
        inputManager: inputService
        weatherManager: weatherBackend
        controlCentreService: controlCentreManager

        panelWindow: panel

        notificationManager: notificationBackend

        // Connect Calendar state.
        calendarPopupOpen:
            panel.activePopup === "calendar-clock"

        weatherPopupOpen:
            panel.activePopup === "weather"

        powerPopupOpen:
            panel.activePopup === "power-management"

        inputPopupOpen:
            panel.activePopup === "input-keyboard"

        controlCentrePopupOpen:
            panel.activePopup === "control-centre"

        anchors.horizontalCenter: parent.horizontalCenter

        y: appSettings.topOffset

        // Handle module requests.
        onModuleRequested: (requestedId) => {

            // System Information module button
            // and Idle logo both open Dashboard.
            const targetId =
                requestedId === "system-info"
                ? "dashboard"
                : requestedId

            if (targetId === "settings") {

                panel.settingsWindowOpen = true

                return
            }    

            // =================================
            // DASHBOARD AND SPOTLIGHT
            // =================================

            if (
                targetId === "dashboard"
                || targetId === "spotlight"
            ) {

                // Dashboard can be launched directly
                // from Idle, before PillModule is open.
                if (!island.moduleOpen)
                    island.openModules()

                panel.activePopup =
                    panel.activePopup === targetId
                    ? ""
                    : targetId

                return
            }

            // =================================
            // EXISTING POPUPS
            // =================================

            if (
                targetId === "calendar-clock"
                || targetId === "weather"
                || targetId === "power-management"
                || targetId === "input-keyboard"
                || targetId === "control-centre"
            ) {

                panel.activePopup =
                    panel.activePopup === targetId
                    ? ""
                    : targetId

                return
            }

            console.warn(
                "[Shell] Unknown module requested:",
                requestedId
            )
        }
    }

    // SPOTLIGHT INPUT HANDLER
    onActivePopupChanged: {
        if (activePopup !== "spotlight")
            return

        Qt.callLater(() => {

            if (panel.activePopup === "spotlight") {
                island.requestSpotlightFocus()
            }
        })
    }

    // =================================
    // IDLE WORK AREA RESERVATION
    // =================================

    PanelWindow {
        id: idleWorkAreaReservation

        screen: panel.screen

        anchors {
            top: true
            left: true
            right: true
        }

        // Permanent workspace reservation.
        // Never changes when a popup opens or closes.

        visible: true

        implicitHeight:
            appSettings.idleReservedTopHeight

        exclusiveZone:
            appSettings.idleReservedTopHeight

        exclusionMode:
            ExclusionMode.Normal

        color: "transparent"

        surfaceFormat.opaque: false

        WlrLayershell.layer:
            WlrLayer.Top

        WlrLayershell.keyboardFocus:
            WlrKeyboardFocus.None

        // Completely click-through.
        mask: Region {
            item: null
        }
    }

    // =================================
    // NOTIFICATION OVERLAY WINDOW
    // =================================

    PanelWindow {
        id: notificationOverlayWindow

        screen: panel.screen

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        visible:
            island.notificationCentrePopupVisible
            || notificationBackend.bannerVisible

        color: "transparent"

        surfaceFormat.opaque: false

        exclusionMode: ExclusionMode.Ignore

        // Render above normal applications and panels.
        WlrLayershell.layer:
            WlrLayer.Overlay

        // No keyboard focus stealing.
        WlrLayershell.keyboardFocus:
            WlrKeyboardFocus.None

        // =================================
        // INPUT MASK
        // =================================

        mask: Region {
            id: notificationOverlayMask

            intersection: Intersection.Combine

            item:
                island.notificationCentrePopupOpen
                ? notificationOverlayRoot
                : notificationBackend.bannerVisible
                    ? notificationBanner.inputRegion
                    : null
        }

        // =================================
        // OVERLAY CONTENT
        // =================================

        Item {
            id: notificationOverlayRoot

            anchors.fill: parent

            // ---------------------------------
            // FULLSCREEN NOTIFICATION CENTRE
            // ---------------------------------

            NotificationCentrePopup {
                id: notificationCentrePopupContent

                anchors.fill: parent

                visible:
                    island.notificationCentrePopupVisible

                settings: appSettings
                manager: notificationBackend

                active:
                    island.notificationCentrePopupOpen

                onCloseRequested:
                    island.closeNotificationCentrePopup()

                onCloseAnimationFinished:
                    island.finishNotificationCentrePopupClose()
            }

            // ---------------------------------
            // FLOATING NOTIFICATION BANNER
            // ---------------------------------

            NotificationBanner {
                id: notificationBanner

                anchors.fill: parent

                settings: appSettings

                notification:
                    notificationBackend.bannerNotification

                active:
                    notificationBackend.bannerVisible
                    && !island.notificationCentrePopupVisible

                onCloseRequested:
                    notificationBackend.closeBanner()
            }
        }
    }

    // =================================
    // ISLAND PARENT POSITION TRACKING
    // =================================

    Connections {
        target: island

        function onXChanged() {
            surfaceMaskRegion.changed()
            idleHoverMaskRegion.changed()
            moduleHoverMaskRegion.changed()
            systemTrayMaskRegion.changed()
            notificationCentreMaskRegion.changed()
        }

        function onYChanged() {
            surfaceMaskRegion.changed()
            idleHoverMaskRegion.changed()
            moduleHoverMaskRegion.changed()
            systemTrayMaskRegion.changed()
            notificationCentreMaskRegion.changed()
        }

        // Notification pill visibility changes.
        function onSystemTrayReadyChanged() {
            Qt.callLater(() => {
                notificationCentreMaskRegion.changed()
                systemTrayMaskRegion.changed()
            })
        }

        function onNotificationCentreHasNotificationsChanged() {
            Qt.callLater(() => {
                notificationCentreMaskRegion.changed()
            })
        }

        // Interaction ownership changes.
        function onModuleOpenChanged() {
            Qt.callLater(() => {
                idleHoverMaskRegion.changed()
                moduleHoverMaskRegion.changed()
                systemTrayMaskRegion.changed()
                notificationCentreMaskRegion.changed()
                notificationOverlayMask.changed()
            })
        }

        // Update geometry only after Island morph completes.
        function onSurfaceMorphFinished() {
            Qt.callLater(() => {
                notificationCentreMaskRegion.changed()
                systemTrayMaskRegion.changed()
                notificationOverlayMask.changed()
            })
        }

        function onNotificationCentrePopupVisibleChanged() {
            Qt.callLater(() => {
                notificationOverlayMask.changed()
            })
        }
    }

    // =================================
    // NOTIFICATION OVERLAY SYNCHRONIZATION
    // =================================

    Connections {
        target: notificationBackend

        function onBannerVisibleChanged() {
            Qt.callLater(() => {
                notificationOverlayMask.changed()
            })
        }
    }

    Connections {
        target: notificationBanner

        function onExpandedChanged() {
            Qt.callLater(() => {
                notificationOverlayMask.changed()
            })
        }
    }

    PowerManager {
        id: powerBackend
    }

    InputManager {
        id: inputService

        settings: appSettings
    }

    SystemInfoManager {
        id: systemInfoBackend
    }

    CapabilityManager {
        id: capabilityBackend
    }

    WeatherManager {
        id: weatherBackend

        settings: appSettings
    }

    CommandManager {
        id: commandBackend
    }

    ApplicationManager {
        id: applicationBackend
    }

    ConnectivityManager {
        id: connectivityBackend

        settings: appSettings
    }

    MediaManager {
        id: mediaBackend

        monitoring:
            panel.activePopup === "control-centre"
    }

    // =================================
    // DYNAMIC ISLAND SETTINGS WINDOW
    // =================================

    PanelWindow {
        id: settingsOverlayPanel

        screen: panel.screen

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        visible:
            panel.settingsWindowOpen

        color: "transparent"

        surfaceFormat.opaque: false

        exclusionMode:
            ExclusionMode.Ignore

        WlrLayershell.layer:
            WlrLayer.Overlay

        WlrLayershell.keyboardFocus:
            WlrKeyboardFocus.None

        SettingsWindow {
            anchors.fill: parent

            settings: appSettings
            preferences: userPreferences
            capabilities: capabilityBackend

            onCloseRequested:
                panel.settingsWindowOpen = false
        }
    }

    // =================================
    // SYSTEM ACTIONS SERVICE
    // =================================

    SystemActionsManager {
        id: systemActionsBackend

        settings: appSettings
    }

    // =================================
    // NOTIFICATION SERVICE
    // =================================

    NotificationManager {
        id: notificationBackend
    }

    // =================================
    // QUICK TOGGLE SERVICE
    // =================================

    QuickToggleManager {
        id: quickToggleBackend

        settings: appSettings
    }

    // =================================
    // VOLUME AND BRIGHTNESS SERVICE
    // =================================

    SystemLevelsManager {
        id: levelsBackend

        monitoring:
            panel.activePopup === "control-centre"
    }

    // =================================
    // CONTROL CENTRE MANAGER
    // =================================

    ControlCentreManager {
        id: controlCentreManager

        connectivityService: connectivityBackend
        powerService: powerBackend
        mediaService: mediaBackend
        systemActionsService: systemActionsBackend
        quickToggleService: quickToggleBackend
        levelsService: levelsBackend
    }
}

