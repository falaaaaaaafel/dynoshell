import QtQuick
import "../popup"

// The island's popups, each in its own PopupViewport: the part of the
// growing or shrinking island surface below the module row.
Item {
    id: root

    anchors.fill: parent

    required property var controller
    required property var surfaceItem

    readonly property var settings: controller.settings

    readonly property bool wifiPasswordDialogOpen: controlCentreContent.wifiPasswordDialogOpen

    // The Calendar popup's reminder form is open (it takes the keyboard).
    readonly property bool calendarEditorOpen: calendarContent.editing

    function closeCalendarEditor() {
        calendarContent.closeEditor()
    }

    readonly property real controlCentreContentTargetHeight: controlCentreContent.targetHeight

    // The notification centre is as tall as its list (up to a maximum).
    readonly property real notificationsContentHeight: notificationsContent.implicitHeight

    readonly property real notificationsMaximumHeight: notificationsContent.maximumHeight

    function requestSpotlightFocus() {
        if (
            !controller.spotlightPopupOpen
            || !spotlightViewport.visible
            || !spotlightViewport.enabled
        )
            return

        spotlightContent.requestSearchFocus()
    }

    // =================================
    // SYSTEM DASHBOARD
    // =================================

    PopupViewport {
        id: dashboardViewport

        open: controller.dashboardPopupOpen
        closing: controller.dashboardClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.dashboardPopupGap
        fit: controller.dashboardFit
        bottomInset: controller.dashboardPopupSideInset

        // As wide as the surface; the popup is centred in it.
        width: surfaceItem.width
        z: 8

        visible: controller.moduleOpen && shown
            && !(controller.spotlightPopupOpen || controller.calendarPopupOpen
                || controller.weatherPopupOpen || controller.powerPopupOpen
                || controller.inputPopupOpen || controller.controlCentrePopupOpen)

        enabled: open && holds(root.settings.dashboardPopupHeight)

        SystemDashboardPopup {

            settings: root.settings

            systemInfo: controller.systemInfoManager
            powerManager: controller.powerManager
            updateAttention: controller.updateAttention

            sharedSurfaceParentRadius: dashboardViewport.surfaceRadius
            sharedSurfaceSideInset: controller.dashboardPopupHorizontalInset / dashboardViewport.fit

            active: controller.dashboardPopupOpen

            width: controller.dashboardPopupViewportWidth
            height: root.settings.dashboardPopupHeight

            x: (dashboardViewport.innerWidth - width) / 2
            y: 0

            onSpotlightRequested: controller.moduleRequested("spotlight")
            onSettingsRequested: controller.moduleRequested("settings")
        }
    }

    // =================================
    // SPOTLIGHT
    // =================================

    PopupViewport {
        id: spotlightViewport

        open: controller.spotlightPopupOpen
        closing: controller.spotlightClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.spotlightPopupGap
        fit: controller.spotlightFit
        bottomInset: controller.spotlightPopupSideInset

        width: surfaceItem.width
        z: 9

        visible: controller.moduleOpen && shown
            && !(controller.dashboardPopupOpen || controller.calendarPopupOpen
                || controller.weatherPopupOpen || controller.powerPopupOpen
                || controller.inputPopupOpen || controller.controlCentrePopupOpen)

        enabled: open

        SpotlightPopup {
            id: spotlightContent

            settings: root.settings
            commandManager: controller.commandManager
            applicationManager: controller.applicationManager

            sharedSurfaceParentRadius: spotlightViewport.surfaceRadius
            sharedSurfaceSideInset: controller.spotlightPopupHorizontalInset / spotlightViewport.fit

            active: controller.spotlightPopupOpen

            width: controller.spotlightPopupViewportWidth
            height: root.settings.spotlightPopupHeight

            x: (spotlightViewport.innerWidth - width) / 2
            y: 0

            onCloseRequested: controller.moduleRequested("spotlight")
        }

        onEnabledChanged: {
            if (!enabled || !controller.spotlightPopupOpen)
                return

            Qt.callLater(() => {
                if (enabled && controller.spotlightPopupOpen)
                    spotlightContent.requestSearchFocus()
            })
        }
    }

    // =================================
    // CALENDAR
    // =================================

    PopupViewport {
        id: calendarViewport

        open: controller.calendarPopupOpen
        closing: controller.calendarClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.calendarPopupGap
        fit: controller.calendarFit
        bottomInset: controller.calendarPopupSideInset

        width: controller.calendarViewportWidth
        z: 3

        visible: controller.moduleOpen && shown
            && !(controller.weatherPopupOpen || controller.powerPopupOpen
                || controller.inputPopupOpen)

        enabled: open && holds(root.settings.calendarPopupHeight)

        CalendarPopup {
            id: calendarContent

            settings: root.settings
            timeDate: controller.timeDateManager || null
            reminders: controller.reminderManager || null
            alarms: controller.alarmManager || null

            active: controller.calendarPopupOpen

            sharedSurfaceParentRadius: calendarViewport.surfaceRadius
            sharedSurfaceSideInset: controller.calendarPopupHorizontalInset / calendarViewport.fit

            width: calendarViewport.innerWidth
            height: root.settings.calendarPopupHeight
        }
    }

    // =================================
    // WEATHER
    // =================================

    PopupViewport {
        id: weatherViewport

        open: controller.weatherPopupOpen
        closing: controller.weatherClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.weatherPopupGap
        fit: controller.weatherFit
        bottomInset: controller.weatherPopupSideInset

        width: controller.weatherPopupViewportWidth
        z: 4

        visible: controller.moduleOpen && shown
            && !(controller.calendarPopupOpen || controller.powerPopupOpen
                || controller.inputPopupOpen)

        enabled: open && holds(root.settings.weatherPopupHeight)

        WeatherPopup {
            settings: root.settings
            manager: controller.weatherManager

            sharedSurfaceParentRadius: weatherViewport.surfaceRadius
            sharedSurfaceSideInset: controller.weatherPopupHorizontalInset / weatherViewport.fit

            // Fetch weather only when opened.
            active: controller.weatherPopupOpen

            width: weatherViewport.innerWidth
            height: root.settings.weatherPopupHeight
        }
    }

    // =================================
    // POWER MANAGEMENT
    // =================================

    PopupViewport {
        id: powerViewport

        open: controller.powerPopupOpen
        closing: controller.powerClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.powerPopupGap
        fit: controller.powerFit
        bottomInset: controller.powerPopupSideInset

        width: controller.powerPopupViewportWidth
        z: 5

        visible: controller.moduleOpen && shown
            && !(controller.calendarPopupOpen || controller.weatherPopupOpen
                || controller.inputPopupOpen)

        enabled: open && holds(root.settings.powerPopupHeight)

        PowerPopup {
            settings: root.settings
            powerManager: controller.powerManager

            sharedSurfaceParentRadius: powerViewport.surfaceRadius
            sharedSurfaceSideInset: controller.powerPopupHorizontalInset / powerViewport.fit

            active: controller.powerPopupOpen

            width: powerViewport.innerWidth
            height: root.settings.powerPopupHeight
        }
    }

    // =================================
    // INPUT & KEYBOARD
    // =================================

    PopupViewport {
        id: inputViewport

        open: controller.inputPopupOpen
        closing: controller.inputClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.inputPopupGap
        fit: controller.inputFit
        bottomInset: controller.inputPopupSideInset

        width: controller.inputPopupViewportWidth
        z: 6

        visible: controller.moduleOpen && shown
            && !(controller.calendarPopupOpen || controller.weatherPopupOpen
                || controller.powerPopupOpen || controller.controlCentrePopupOpen)

        enabled: open && holds(root.settings.inputPopupHeight)

        InputPopup {
            settings: root.settings
            inputManager: controller.inputManager

            sharedSurfaceParentRadius: inputViewport.surfaceRadius
            sharedSurfaceSideInset: controller.inputPopupHorizontalInset / inputViewport.fit

            active: controller.inputPopupOpen

            width: inputViewport.innerWidth
            height: root.settings.inputPopupHeight
        }
    }

    // =================================
    // CONTROL CENTRE
    // =================================

    PopupViewport {
        id: controlCentreViewport

        open: controller.controlCentrePopupOpen
        closing: controller.controlCentreClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.controlCentreGap
        fit: controller.controlCentreFit
        bottomInset: root.settings.controlCentreOuterInset

        width: controller.controlCentreViewportWidth
        z: 7

        visible: controller.moduleOpen && shown
            && !(controller.calendarPopupOpen || controller.weatherPopupOpen
                || controller.powerPopupOpen || controller.inputPopupOpen)

        enabled: open

        ControlCentrePopup {
            id: controlCentreContent

            settings: root.settings
            manager: controller.controlCentreService

            sharedSurfaceRadius: controlCentreViewport.surfaceRadius

            active: controller.controlCentrePopupOpen
        }
    }

    // =================================
    // NOTIFICATION CENTRE
    // =================================

    PopupViewport {
        id: notificationsViewport

        open: controller.notificationsPopupOpen
        closing: controller.notificationsClosing
        motion: root.settings.motion.global

        surfaceItem: root.surfaceItem
        moduleHeight: root.settings.moduleHeight
        gap: root.settings.notificationsPopupGap
        fit: controller.notificationsFit
        bottomInset: root.settings.notificationsPopupOuterInset

        width: controller.notificationsViewportWidth
        z: 10

        visible: controller.moduleOpen && shown

        enabled: open

        NotificationsPopup {
            id: notificationsContent

            settings: root.settings
            manager: controller.notificationManager

            sharedSurfaceParentRadius: notificationsViewport.surfaceRadius
            sharedSurfaceSideInset: controller.notificationsPopupHorizontalInset / notificationsViewport.fit

            active: controller.notificationsPopupOpen

            width: notificationsViewport.innerWidth

            onClearAllRequested: controller.clearAllNotifications()
        }
    }
}
