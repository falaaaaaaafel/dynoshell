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

    readonly property bool wifiPasswordDialogOpen:
        controlCentreContent.wifiPasswordDialogOpen

    // The Calendar popup's reminder form is open (it takes the keyboard).
    readonly property bool calendarEditorOpen: calendarContent.editing

    function closeCalendarEditor() {
        calendarContent.closeEditor()
    }

    readonly property real controlCentreContentTargetHeight:
        controlCentreContent.targetHeight

    // The notification centre is as tall as its list (up to a maximum).
    readonly property real notificationsContentHeight:
        notificationsContent.implicitHeight

    readonly property real notificationsMaximumHeight:
        notificationsContent.maximumHeight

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
        bottomInset: controller.dashboardPopupSideInset

        // As wide as the surface; the popup is centred in it.
        width: surfaceItem.width
        z: 8

        visible: controller.moduleOpen && shown
            && !(controller.spotlightPopupOpen || controller.calendarPopupOpen
                || controller.weatherPopupOpen || controller.powerPopupOpen
                || controller.inputPopupOpen || controller.controlCentrePopupOpen)

        enabled: open && height >= root.settings.dashboardPopupHeight - 1

        SystemDashboardPopup {
            id: dashboardContent

            settings: root.settings

            systemInfo: controller.systemInfoManager
            powerManager: controller.powerManager
            systemActionsManager: controller.systemActionsManager
            updateAttention: controller.updateAttention

            sharedSurfaceParentRadius: root.surfaceItem.radius
            sharedSurfaceSideInset: controller.dashboardPopupHorizontalInset

            active: controller.dashboardPopupOpen

            width: controller.dashboardPopupViewportWidth
            height: root.settings.dashboardPopupHeight

            x: (dashboardViewport.width - width) / 2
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

            sharedSurfaceParentRadius: root.surfaceItem.radius
            sharedSurfaceSideInset: controller.spotlightPopupHorizontalInset

            active: controller.spotlightPopupOpen

            width: controller.spotlightPopupViewportWidth
            height: root.settings.spotlightPopupHeight

            x: (spotlightViewport.width - width) / 2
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
        bottomInset: controller.calendarPopupSideInset

        width: controller.calendarViewportWidth
        z: 3

        visible: controller.moduleOpen && shown
            && !(controller.weatherPopupOpen || controller.powerPopupOpen
                || controller.inputPopupOpen)

        enabled: open && height >= root.settings.calendarPopupHeight - 1

        CalendarPopup {
            id: calendarContent

            settings: root.settings
            timeDate: controller.timeDateManager || null
            reminders: controller.reminderManager || null
            alarms: controller.alarmManager || null

            active: controller.calendarPopupOpen

            sharedSurfaceParentRadius: root.surfaceItem.radius
            sharedSurfaceSideInset: controller.calendarPopupHorizontalInset

            width: calendarViewport.width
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
        bottomInset: controller.weatherPopupSideInset

        width: controller.weatherPopupViewportWidth
        z: 4

        visible: controller.moduleOpen && shown
            && !(controller.calendarPopupOpen || controller.powerPopupOpen
                || controller.inputPopupOpen)

        enabled: open && height >= root.settings.weatherPopupHeight - 1

        WeatherPopup {
            settings: root.settings
            manager: controller.weatherManager

            sharedSurfaceParentRadius: root.surfaceItem.radius
            sharedSurfaceSideInset: controller.weatherPopupHorizontalInset

            // Fetch weather only when opened.
            active: controller.weatherPopupOpen

            width: weatherViewport.width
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
        bottomInset: controller.powerPopupSideInset

        width: controller.powerPopupViewportWidth
        z: 5

        visible: controller.moduleOpen && shown
            && !(controller.calendarPopupOpen || controller.weatherPopupOpen
                || controller.inputPopupOpen)

        enabled: open && height >= root.settings.powerPopupHeight - 1

        PowerPopup {
            settings: root.settings
            powerManager: controller.powerManager

            sharedSurfaceParentRadius: root.surfaceItem.radius
            sharedSurfaceSideInset: controller.powerPopupHorizontalInset

            active: controller.powerPopupOpen

            width: powerViewport.width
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
        bottomInset: controller.inputPopupSideInset

        width: controller.inputPopupViewportWidth
        z: 6

        visible: controller.moduleOpen && shown
            && !(controller.calendarPopupOpen || controller.weatherPopupOpen
                || controller.powerPopupOpen || controller.controlCentrePopupOpen)

        enabled: open && height >= root.settings.inputPopupHeight - 1

        InputPopup {
            settings: root.settings
            inputManager: controller.inputManager

            sharedSurfaceParentRadius: root.surfaceItem.radius
            sharedSurfaceSideInset: controller.inputPopupHorizontalInset

            active: controller.inputPopupOpen

            width: inputViewport.width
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

            sharedSurfaceRadius: root.surfaceItem.radius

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
        bottomInset: root.settings.notificationsPopupOuterInset

        width: controller.notificationsViewportWidth
        z: 10

        visible: controller.moduleOpen && shown

        enabled: open

        NotificationsPopup {
            id: notificationsContent

            settings: root.settings
            manager: controller.notificationManager

            sharedSurfaceParentRadius: root.surfaceItem.radius
            sharedSurfaceSideInset: controller.notificationsPopupHorizontalInset

            active: controller.notificationsPopupOpen

            width: notificationsViewport.width

            onClearAllRequested: controller.clearAllNotifications()
        }
    }
}
