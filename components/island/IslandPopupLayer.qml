import QtQuick
import "../popup"

Item {
    id: root

    anchors.fill: parent

    required property var controller
    required property var surfaceItem

    readonly property bool wifiPasswordDialogOpen:
        controlCentreContent.wifiPasswordDialogOpen

    readonly property real controlCentreContentTargetHeight:
    controlCentreContent.targetHeight

    // The notification centre is as tall as its list (up to a maximum).
    readonly property real notificationsContentHeight:
        notificationsContent.implicitHeight

    readonly property real notificationsMaximumHeight:
        notificationsContent.maximumHeight

    readonly property alias notificationsPopupItem: notificationsContent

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
    // SYSTEM DASHBOARD VIEWPORT
    // =================================

    Item {
        id: dashboardViewport

        // Clipping boundary follows the actual Island surface.
        width: surfaceItem.width
        x: surfaceItem.x

        y:
            controller.settings.moduleHeight
            + controller.settings.dashboardPopupGap

       height: Math.max(
            0,
            surfaceItem.height
            - y
            - controller.dashboardPopupSideInset
        )

        clip: true
        z: 8

        visible:
            controller.moduleOpen
            && (
                controller.dashboardPopupOpen
                || controller.dashboardClosing
            )
            && !controller.spotlightPopupOpen
            && !controller.calendarPopupOpen
            && !controller.weatherPopupOpen
            && !controller.powerPopupOpen
            && !controller.inputPopupOpen
            && !controller.controlCentrePopupOpen

        enabled:
            controller.dashboardPopupOpen
            && height >= controller.settings.dashboardPopupHeight - 1

        SystemDashboardPopup {
            id: dashboardContent

            settings: controller.settings

            systemInfo: controller.systemInfoManager

            powerManager: controller.powerManager
            systemActionsManager: controller.systemActionsManager

            sharedSurfaceParentRadius:
                surfaceItem.radius

            sharedSurfaceSideInset:
                controller.dashboardPopupHorizontalInset

            active:
                controller.dashboardPopupOpen

            // Keep natural popup geometry.
            width: controller.dashboardPopupViewportWidth
            height: controller.settings.dashboardPopupHeight

            // Center inside the current surface boundary.
            x: (dashboardViewport.width - width) / 2

            y: 0

            onSpotlightRequested:
                controller.moduleRequested("spotlight")
            
            onSettingsRequested:
                controller.moduleRequested("settings")
        }
    }

    // =================================
    // SPOTLIGHT VIEWPORT
    // =================================

    Item {
        id: spotlightViewport

        width: surfaceItem.width
        x: surfaceItem.x

        y:
            controller.settings.moduleHeight
            + controller.settings.spotlightPopupGap

        height: Math.max(
            0,
            surfaceItem.height
            - y
            - controller.spotlightPopupSideInset
        )

        clip: true
        z: 9

        visible:
            controller.moduleOpen
            && (
                controller.spotlightPopupOpen
                || controller.spotlightClosing
            )
            && !controller.dashboardPopupOpen
            && !controller.calendarPopupOpen
            && !controller.weatherPopupOpen
            && !controller.powerPopupOpen
            && !controller.inputPopupOpen
            && !controller.controlCentrePopupOpen

        enabled: controller.spotlightPopupOpen

        SpotlightPopup {
            id: spotlightContent

            settings: controller.settings
            commandManager: controller.commandManager
            applicationManager: controller.applicationManager

            sharedSurfaceParentRadius:
                surfaceItem.radius

            sharedSurfaceSideInset:
                controller.spotlightPopupHorizontalInset

            active:
                controller.spotlightPopupOpen

            width: controller.spotlightPopupViewportWidth

            height:
                controller.settings.spotlightPopupHeight

            x: (spotlightViewport.width - width) / 2

            y: 0

            onCloseRequested:
                controller.moduleRequested("spotlight")
        }

        onEnabledChanged: {

            if (!enabled || !controller.spotlightPopupOpen)
                return

            Qt.callLater(() => {

                if (
                    enabled
                    && controller.spotlightPopupOpen
                ) {
                    spotlightContent.requestSearchFocus()
                }
            })
        }
    }
    
    // =================================
    // CALENDAR VIEWPORT
    // =================================

    Item {
        id: calendarViewport

        // Center calendar inside the shared surfaceItem.
        width: controller.calendarViewportWidth
               
        x: surfaceItem.x + (surfaceItem.width - width) / 2

        // Position directly below Pill Module.
        y: controller.settings.moduleHeight
           + controller.settings.calendarPopupGap

        // Reveal calendar as the surface expands.
        height: Math.max(
            0,
            surfaceItem.height
                - y
                - controller.calendarPopupSideInset
        )

        clip: true
        z: 3

        visible:
            controller.moduleOpen
            && (
                controller.calendarPopupOpen
                || controller.calendarClosing
            )
            && !controller.weatherPopupOpen
            && !controller.powerPopupOpen
            && !controller.inputPopupOpen

        enabled:
            controller.calendarPopupOpen
            && height >= controller.settings.calendarPopupHeight - 1

        CalendarPopup {
            id: calendarContent

            settings: controller.settings
            timeDate: controller.timeDateManager || null

            active: controller.calendarPopupOpen   

    sharedSurfaceParentRadius: surfaceItem.radius

    sharedSurfaceSideInset:
        controller.calendarPopupHorizontalInset

            width: calendarViewport.width
            height: controller.settings.calendarPopupHeight

            x: 0
            y: 0
        }
    }


    // =================================
    // WEATHER VIEWPORT
    // =================================

    Item {
        id: weatherViewport

        // Weather popup width.
        width: controller.weatherPopupViewportWidth
        // Center inside the shared surfaceItem.
        x: surfaceItem.x + (surfaceItem.width - width) / 2

        // Position directly below Pill Module.
        y: controller.settings.moduleHeight
           + controller.settings.weatherPopupGap

        // Reveal according to surface height.
        height: Math.max(
            0,
            surfaceItem.height
                - y
                - controller.weatherPopupSideInset
        )

        clip: true
        z: 4

        visible:
    controller.moduleOpen
    && (
        controller.weatherPopupOpen
        || controller.weatherClosing
    )
    && !controller.calendarPopupOpen
    && !controller.powerPopupOpen
    && !controller.inputPopupOpen

        enabled:
            controller.weatherPopupOpen
            && height >= controller.settings.weatherPopupHeight - 1

        // Actual weather component.
        WeatherPopup {
            id: weatherContent

            settings: controller.settings
            manager: controller.weatherManager

            sharedSurfaceParentRadius: surfaceItem.radius

            sharedSurfaceSideInset:
                controller.weatherPopupHorizontalInset

            // Fetch weather only when opened.
            active: controller.weatherPopupOpen

            width: weatherViewport.width
            height: controller.settings.weatherPopupHeight

            x: 0
            y: 0
        }
    }

    // =================================
    // POWER MANAGEMENT VIEWPORT
    // =================================

    Item {
        id: powerViewport

        width: controller.powerPopupViewportWidth

        x: surfaceItem.x + (surfaceItem.width - width) / 2

        y: controller.settings.moduleHeight
        + controller.settings.powerPopupGap

        height: Math.max(
            0,
            surfaceItem.height
                - y
                - controller.powerPopupSideInset
        )

        clip: true
        z: 5

        visible:
            controller.moduleOpen
            && (
                controller.powerPopupOpen
                || controller.powerClosing
            )
            && !controller.calendarPopupOpen
            && !controller.weatherPopupOpen
            && !controller.inputPopupOpen

        enabled:
            controller.powerPopupOpen
            && height >= controller.settings.powerPopupHeight - 1

        PowerPopup {
            id: powerContent

            settings: controller.settings

            sharedSurfaceParentRadius: surfaceItem.radius

            active: controller.powerPopupOpen

            sharedSurfaceSideInset:
                controller.powerPopupHorizontalInset

            powerManager: controller.powerManager

            width: powerViewport.width
            height: controller.settings.powerPopupHeight

            x: 0
            y: 0
        }
    }

    // =================================
    // INPUT & KEYBOARD VIEWPORT
    // =================================

    Item {
        id: inputViewport

        width: controller.inputPopupViewportWidth

        x: surfaceItem.x + (surfaceItem.width - width) / 2

        y: controller.settings.moduleHeight
        + controller.settings.inputPopupGap

        height: Math.max(
            0,
            surfaceItem.height
                - y
                - controller.inputPopupSideInset
        )

        clip: true
        z: 6

        visible:
            controller.moduleOpen
            && (
                controller.inputPopupOpen
                || controller.inputClosing
            )
            && !controller.calendarPopupOpen
            && !controller.weatherPopupOpen
            && !controller.powerPopupOpen
            && !controller.controlCentrePopupOpen

        enabled:
            controller.inputPopupOpen
            && height >= controller.settings.inputPopupHeight - 1

        InputPopup {
            id: inputContent

            settings: controller.settings

            sharedSurfaceParentRadius: surfaceItem.radius

            inputManager: controller.inputManager

            sharedSurfaceSideInset:
                controller.inputPopupHorizontalInset

            active: controller.inputPopupOpen

            width: inputViewport.width
            height: controller.settings.inputPopupHeight

            x: 0
            y: 0
        }
    }


    // =================================
    // CONTROL CENTRE VIEWPORT
    // =================================

    Item {
        id: controlCentreViewport

        width: controller.controlCentreViewportWidth

        x: surfaceItem.x + (surfaceItem.width - width) / 2

        y: controller.settings.moduleHeight
            + controller.settings.controlCentreGap

        height: Math.max(
            0,
            surfaceItem.height
                - y
                - controller.settings.controlCentreOuterInset
        )

        clip: true
        z: 7

        visible:
            controller.moduleOpen
            && (
                controller.controlCentrePopupOpen
                || controller.controlCentreClosing
            )
            && !controller.calendarPopupOpen
            && !controller.weatherPopupOpen
            && !controller.powerPopupOpen
            && !controller.inputPopupOpen

        enabled: controller.controlCentrePopupOpen

        ControlCentrePopup {
            id: controlCentreContent

            settings: controller.settings

            sharedSurfaceRadius: surfaceItem.radius

            manager: controller.controlCentreService

            active: controller.controlCentrePopupOpen

        }
    }

    // =================================
    // NOTIFICATION CENTRE VIEWPORT
    // =================================

    Item {
        id: notificationsViewport

        width: controller.notificationsViewportWidth

        x: surfaceItem.x + (surfaceItem.width - width) / 2

        y: controller.settings.moduleHeight
            + controller.settings.notificationsPopupGap

        height: Math.max(
            0,
            surfaceItem.height
                - y
                - controller.settings.notificationsPopupOuterInset
        )

        clip: true
        z: 10

        visible:
            controller.moduleOpen
            && (
                controller.notificationsPopupOpen
                || controller.notificationsClosing
            )

        enabled: controller.notificationsPopupOpen

        NotificationsPopup {
            id: notificationsContent

            settings: controller.settings
            manager: controller.notificationManager

            sharedSurfaceParentRadius: surfaceItem.radius
            sharedSurfaceSideInset: controller.notificationsPopupHorizontalInset

            active: controller.notificationsPopupOpen

            width: notificationsViewport.width

            onClearAllRequested: controller.clearAllNotifications()
        }
    }
}
