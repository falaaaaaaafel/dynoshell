import Quickshell
import QtQuick
import "idle"
import "pill"
import "animations"
import "island"
import "tray"
import "notifications"
import "theme"

Item {
    id: root

    // ===============================
    // PROPERTY
    //================================

    required property var settings
    required property var powerManager
    required property var inputManager
    required property var controlCentreService
    required property var panelWindow
    required property var notificationManager
    required property var systemInfoManager
    required property var systemActionsManager
    required property var commandManager
    required property var applicationManager

    signal moduleRequested(string moduleId)
    signal surfaceMorphFinished()

    // =================================
    // STATE
    // =================================

    property bool moduleOpen: false
    property bool systemTrayReady: true
    property bool systemTrayRevealPending: false

    property bool notificationCentrePopupOpen: false
    property bool notificationCentrePopupClosing: false

    readonly property bool notificationCentrePopupVisible:
        notificationCentrePopupOpen
        || notificationCentrePopupClosing

    property string contentMode: "idle"

    property bool controlCentrePopupOpen: false
    property bool controlCentreClosing: false

    readonly property bool wifiPasswordDialogOpen:
    popupLayer.wifiPasswordDialogOpen

    property bool surfaceSyncReady: false

    property bool calendarClosing: false

    // Calendar state
    property bool calendarPopupOpen: false

    // Exposed input regions for shell.qml.
    property alias surfaceInputRegion: surface

    // Only expose the actual interactive Idle hover area.
    property alias idleHoverInputRegion:
        idle.hoverInputRegion

    property alias systemTrayInputRegion:
    systemTrayPill

    readonly property bool systemTrayHasItems:
        systemTrayPill.hasItems

    property alias notificationCentreInputRegion:
        notificationCentrePill

    readonly property bool notificationCentreHasNotifications:
        notificationCentrePill.hasNotifications

    property alias moduleHoverInputRegion:
        hoverLayer.moduleInputRegion

    // Weather state
    property bool weatherPopupOpen: false
    property bool weatherClosing: false

    // Power Management state
    property bool powerPopupOpen: false
    property bool powerClosing: false

    // Input & Keyboard state
    property bool inputPopupOpen: false
    property bool inputClosing: false

    // =================================
    // SYSTEM DASHBOARD
    // =================================

    property bool dashboardPopupOpen: false
    property bool dashboardClosing: false

    // =================================
    // SPOTLIGHT
    // =================================

    property bool spotlightPopupOpen: false
    property bool spotlightClosing: false

    // =================================
    // POPUP SURFACE INPUT LIFECYCLE
    // =================================

    // The expanded Surface is needed for pointer input
    // only while a popup is opening, active or closing.

    readonly property bool popupSurfaceInputActive:

        calendarPopupOpen
        || calendarClosing

        || weatherPopupOpen
        || weatherClosing

        || powerPopupOpen
        || powerClosing

        || inputPopupOpen
        || inputClosing

        || controlCentrePopupOpen
        || controlCentreClosing

        || dashboardPopupOpen
        || dashboardClosing

        || spotlightPopupOpen
        || spotlightClosing

    readonly property string activeModuleId: {

        // Currently open popup.
        if (dashboardPopupOpen || spotlightPopupOpen)
            return "system-info"

        if (dashboardClosing || spotlightClosing)
            return "system-info"

        if (controlCentrePopupOpen)
            return "control-centre"

        if (calendarPopupOpen)
            return "calendar-clock"

        if (weatherPopupOpen)
            return "weather"

        if (powerPopupOpen)
            return "power-management"

        if (inputPopupOpen)
            return "input-keyboard"

        // Closing popup.
        if (controlCentreClosing)
            return "control-centre"

        if (calendarClosing)
            return "calendar-clock"

        if (weatherClosing)
            return "weather"

        if (powerClosing)
            return "power-management"

        if (inputClosing)
            return "input-keyboard"

        return ""
    }

    // =================================
    // UNIFIED POINTER STATE
    // =================================

    // =================================
    // UNIFIED POINTER STATE
    // =================================

    readonly property bool pointerWithinInteractiveArea:
        hoverLayer.hovered
        || (
            moduleOpen
            && moduleViewportHover.hovered
        )

    // Dedicated, stable Idle hover detection.
    readonly property bool idleHovered: idle.hovered

    // =================================
    // TARGET GEOMETRY
    // =================================

    readonly property real idleTargetWidth: idleHovered ? idle.expandedWidth : idle.compactWidth

    readonly property real idleTargetHeight:
        idleHovered
        ? settings.expandedHeight
        : settings.pillHeight

    
    // =================================
    // UNIVERSAL POPUP WIDTH
    // =================================

    readonly property real activePopupContentWidth: {
        if (dashboardPopupOpen)
            return settings.dashboardPopupWidth

        if (spotlightPopupOpen)
            return spotlightPopupViewportWidth

        if (controlCentrePopupOpen)
            return settings.controlCentreWidth

        if (calendarPopupOpen)
            return settings.calendarPopupWidth

        if (weatherPopupOpen)
            return settings.weatherPopupWidth

        if (powerPopupOpen)
            return settings.powerPopupWidth

        if (inputPopupOpen)
            return settings.inputPopupWidth   

        return 0
    }

    readonly property real activePopupOuterInset: {
        if (dashboardPopupOpen)
            return settings.dashboardPopupOuterInset

        if (spotlightPopupOpen)
            return settings.spotlightPopupOuterInset


        if (controlCentrePopupOpen)
            return settings.controlCentreOuterInset

        if (calendarPopupOpen)
            return settings.calendarPopupOuterInset

        if (weatherPopupOpen)
            return settings.weatherPopupOuterInset

        if (powerPopupOpen)
            return settings.powerPopupOuterInset

        if (inputPopupOpen)
            return settings.inputPopupOuterInset

        return 0
    }

    // Natural content width or popup width,
    // whichever is larger.
    readonly property real moduleContentWidth:
        Math.max(
            pillModule.implicitWidth,
            activePopupContentWidth
        )

    // Shared surface always includes equal
    // horizontal margins around its content.
    readonly property real targetSurfaceWidth:
        moduleOpen
        ? moduleContentWidth
            + activePopupOuterInset * 2
        : idleTargetWidth

    // =================================
    // SYSTEM DASHBOARD GEOMETRY
    // =================================

    readonly property real dashboardPopupViewportWidth:
        Math.max(
            settings.dashboardPopupWidth,
            pillModule.implicitWidth
        )

    // Stable vertical/bottom inset.
    readonly property real dashboardPopupSideInset:
        settings.dashboardPopupOuterInset

    // Horizontal inset follows the actual rendered surface.
    readonly property real dashboardPopupHorizontalInset:
        Math.max(
            0,
            (
                surface.width
                - dashboardPopupViewportWidth
            ) / 2
        )

    readonly property real dashboardExpandedHeight:
        settings.moduleHeight
        + settings.dashboardPopupGap
        + settings.dashboardPopupHeight
        + dashboardPopupSideInset

    // =================================
    // SPOTLIGHT GEOMETRY
    // =================================

   readonly property real spotlightPopupViewportWidth:
        settings.spotlightPopupMatchModuleWidth
        ? pillModule.implicitWidth
        : Math.max(
            settings.spotlightPopupWidth,
            pillModule.implicitWidth
        )

    readonly property real spotlightPopupSideInset:
        settings.spotlightPopupOuterInset

    readonly property real spotlightPopupHorizontalInset:
        Math.max(
            0,
            (
                surface.width
                - spotlightPopupViewportWidth
            ) / 2
        )

    readonly property real spotlightExpandedHeight:
        settings.moduleHeight
        + settings.spotlightPopupGap
        + settings.spotlightPopupHeight
        + spotlightPopupSideInset
    
    // =================================
    // CALENDAR GEOMETRY
    // =================================

    readonly property real calendarViewportWidth:
        Math.max(
            settings.calendarPopupWidth,
            pillModule.implicitWidth
        )

    // Stable bottom inset for the entire popup lifecycle.
    readonly property real calendarPopupSideInset:
        settings.calendarPopupOuterInset

    // Actual horizontal inset follows the animated surface.
    readonly property real calendarPopupHorizontalInset:
        Math.max(
            0,
            (surface.width - calendarViewportWidth) / 2
        )

    readonly property real calendarExpandedHeight:
        settings.moduleHeight
        + settings.calendarPopupGap
        + settings.calendarPopupHeight
        + calendarPopupSideInset

    // =================================
    // WEATHER GEOMETRY
    // =================================

    readonly property real weatherPopupViewportWidth:
    Math.max(
        settings.weatherPopupWidth,
        pillModule.implicitWidth
    )

    readonly property real weatherPopupSideInset:
        settings.weatherPopupOuterInset

    readonly property real weatherPopupHorizontalInset:
        Math.max(
            0,
            (
                surface.width
                - weatherPopupViewportWidth
            ) / 2
        )

    readonly property real weatherExpandedHeight:
        settings.moduleHeight
        + settings.weatherPopupGap
        + settings.weatherPopupHeight
        + weatherPopupSideInset

    // =================================
    // POWER GEOMETRY
    // =================================
    readonly property real powerPopupViewportWidth:
        Math.max(
            settings.powerPopupWidth,
            pillModule.implicitWidth
        )

    readonly property real powerPopupSideInset:
    settings.powerPopupOuterInset

    readonly property real powerPopupHorizontalInset:
        Math.max(
            0,
            (
                surface.width
                - powerPopupViewportWidth
            ) / 2
        )

    readonly property real powerExpandedHeight:
        settings.moduleHeight
        + settings.powerPopupGap
        + settings.powerPopupHeight
        + powerPopupSideInset

    // =================================
    // INPUT POPUP GEOMETRY
    // =================================
    readonly property real inputPopupViewportWidth:
        Math.max(
            settings.inputPopupWidth,
            pillModule.implicitWidth
        )

    readonly property real inputPopupSideInset:
    settings.inputPopupOuterInset

    readonly property real inputPopupHorizontalInset:
        Math.max(
            0,
            (
                surface.width
                - inputPopupViewportWidth
            ) / 2
        )

    readonly property real inputExpandedHeight:
        settings.moduleHeight
        + settings.inputPopupGap
        + settings.inputPopupHeight
        + inputPopupSideInset   

    // =================================
    // CONTROL CENTRE GEOMETRY
    // =================================

    readonly property real controlCentreViewportWidth:
        Math.max(
            settings.controlCentreWidth,
            pillModule.implicitWidth
        )

    readonly property real controlCentreExpandedHeight:
        settings.moduleHeight
        + settings.controlCentreGap
        + popupLayer.controlCentreContentTargetHeight
        + settings.controlCentreOuterInset

    readonly property real controlCentreMaximumHeight:
        settings.controlCentreHeight
        + settings.controlCentrePowerActionSize
        + settings.controlCentreSectionSpacing
        + settings.controlCentreConnectivityDetailsHeight
        + settings.controlCentreSectionSpacing

    // Surface height
    readonly property real targetSurfaceHeight:

        moduleOpen
        ? (
            controlCentrePopupOpen
            ? controlCentreExpandedHeight

            : dashboardPopupOpen
            ? dashboardExpandedHeight

            : spotlightPopupOpen
            ? spotlightExpandedHeight

            : calendarPopupOpen
            ? calendarExpandedHeight

            : weatherPopupOpen
            ? weatherExpandedHeight

            : powerPopupOpen
            ? powerExpandedHeight

            : inputPopupOpen
            ? inputExpandedHeight

            : settings.moduleHeight
        )
        : idleTargetHeight

    // =================================
    // TARGET SURFACE CORNER RADIUS
    // =================================

    readonly property real targetSurfaceRadius: {

        const targetWidth =
            Math.max(0, root.targetSurfaceWidth)

        const targetHeight =
            Math.max(0, root.targetSurfaceHeight)

        let popupRadius = 0

        // Keep the same priority as targetSurfaceHeight.
        if (root.moduleOpen && root.controlCentrePopupOpen) {
            popupRadius = root.settings.controlCentreRadius

        } else if (root.moduleOpen && root.dashboardPopupOpen) {
            popupRadius = root.settings.dashboardPopupRadius

        } else if (root.moduleOpen && root.spotlightPopupOpen) {
            popupRadius = root.settings.spotlightPopupRadius

        } else if (root.moduleOpen && root.calendarPopupOpen) {
            popupRadius = root.settings.calendarPopupRadius

        } else if (root.moduleOpen && root.weatherPopupOpen) {
            popupRadius = root.settings.weatherPopupRadius

        } else if (root.moduleOpen && root.powerPopupOpen) {
            popupRadius = root.settings.powerPopupRadius

        } else if (root.moduleOpen && root.inputPopupOpen) {
            popupRadius = root.settings.inputPopupRadius
        }

        // Popup surface radius.
        if (popupRadius > 0) {
            return root.settings.concentricRadius(
                popupRadius,
                0,
                targetWidth,
                targetHeight
            )
        }

        // Compact / module surface radius.
        return Math.max(
            0,
            Math.min(
                targetHeight * root.settings.pillRadiusRatio,
                targetHeight / 2,
                targetWidth / 2
            )
        )
    }

    // Expose the radius currently rendered by the morph controller.
    readonly property real surfaceCornerRadius:
        morphController.surfaceRadius    
        
    // =================================
    // INTERACTION GEOMETRY
    // =================================

    readonly property real idleHitWidth:
        idle.expandedWidth
        + settings.hoverAreaPaddingX * 2

   readonly property real idleHitHeight:
    settings.expandedHeight
    + settings.hoverAreaPaddingY * 2

    readonly property real moduleHitWidth:
        pillModule.implicitWidth
        + settings.hoverAreaPaddingX * 2

    readonly property real moduleHitHeight:
        settings.moduleHeight
        + settings.hoverAreaPaddingY

    
    // =================================
    // STABLE ROOT SIZE
    // =================================

    function expandedSurfaceWidth(contentWidth, outerInset) {
        return Math.max(
            pillModule.implicitWidth,
            contentWidth
        ) + Math.max(0, outerInset) * 2
    }

    readonly property real reservedSurfaceWidth:
        Math.max(
            pillModule.implicitWidth,

            expandedSurfaceWidth(
                settings.dashboardPopupWidth,
                settings.dashboardPopupOuterInset
            ),

            expandedSurfaceWidth(
                settings.spotlightPopupWidth,
                settings.spotlightPopupOuterInset
            ),

            expandedSurfaceWidth(
                settings.calendarPopupWidth,
                settings.calendarPopupOuterInset
            ),

            expandedSurfaceWidth(
                settings.weatherPopupWidth,
                settings.weatherPopupOuterInset
            ),

            expandedSurfaceWidth(
                settings.powerPopupWidth,
                settings.powerPopupOuterInset
            ),

            expandedSurfaceWidth(
                settings.inputPopupWidth,
                settings.inputPopupOuterInset
            ),

            expandedSurfaceWidth(
                settings.controlCentreWidth,
                settings.controlCentreOuterInset
            )
        )

    implicitWidth: Math.max(
        idleHitWidth,
        moduleHitWidth,
        reservedSurfaceWidth
            + settings.hoverAreaPaddingX * 2
    )

    // =================================
    // POPUP HEIGHT RESERVATION
    // =================================

    function popupReservationHeight(
        popupHeight,
        popupGap,
        outerInset
    ) {
        return settings.moduleHeight
            + popupGap
            + popupHeight
            + Math.max(0, outerInset)
    }

    readonly property real reservedIslandHeight:
        Math.max(
            idleHitHeight,
            moduleHitHeight,

            popupReservationHeight(
                settings.dashboardPopupHeight,
                settings.dashboardPopupGap,
                settings.dashboardPopupOuterInset
            ),

            popupReservationHeight(
                settings.spotlightPopupHeight,
                settings.spotlightPopupGap,
                settings.spotlightPopupOuterInset
            ),

            popupReservationHeight(
                settings.calendarPopupHeight,
                settings.calendarPopupGap,
                settings.calendarPopupOuterInset
            ),

            popupReservationHeight(
                settings.weatherPopupHeight,
                settings.weatherPopupGap,
                settings.weatherPopupOuterInset
            ),

            popupReservationHeight(
                settings.powerPopupHeight,
                settings.powerPopupGap,
                settings.powerPopupOuterInset
            ),

            popupReservationHeight(
                settings.inputPopupHeight,
                settings.inputPopupGap,
                settings.inputPopupOuterInset
            ),

            popupReservationHeight(
                controlCentreMaximumHeight,
                settings.controlCentreGap,
                settings.controlCentreOuterInset
            )
        ) + settings.hoverAreaPaddingY

    implicitHeight: reservedIslandHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // SHARED CLOCK
    // =================================

    SystemClock {
        id: systemClock
        precision: SystemClock.Minutes
    }

    // =================================
    // HOVER INTERACTION LAYER
    // =================================

    IslandHoverLayer {
        id: hoverLayer

        anchors.fill: parent
        z: 1

        controller: root
    }

    // =================================
    // SHARED SURFACE SHADOW
    // =================================

    GlobalShadow {
        id: surfaceShadow

        x: surface.x
        y: surface.y

        width: surface.width
        height: surface.height

        z: 0

        shadowSettings:
            root.settings.shadowSettings

        cornerRadius:
            surface.radius
    }

    // =================================
    // SHARED SURFACE
    // =================================

    IslandSurface {
        id: surface

        controller: root

        width: morphController.surfaceWidth
        height: morphController.surfaceHeight

        x: (root.width - width) / 2
        y: 0
    }
        
    function requestSpotlightFocus() {
        popupLayer.requestSpotlightFocus()
    }

    // =================================
    // IDLE CONTENT
    // =================================

    Idle {
        id: idle

        settings: root.settings
        timeSource: systemClock
        surfaceHeight: morphController.surfaceHeight

        expanded: root.idleHovered
                // Keep Idle hover separate from System Tray.
                hoverLeftInset:
                    systemTrayPill.hasItems
                    && systemTrayPill.enabled
                    ? Math.max(
                        0,
                        systemTrayPill.x
                        + systemTrayPill.width
                        - idle.x
                    )
                    : 0

                // Keep Idle hover separate from Notification Pill.
                hoverRightInset:
                    notificationCentrePill.hasNotifications
                    && notificationCentrePill.enabled
                    ? Math.max(
                        0,
                        idle.x
                        + idle.width
                        - notificationCentrePill.x
                    )
                    : 0

        tapBlocked: systemTrayPill.pointerHovered || notificationCentrePill.pointerHovered

        // Exact transparent container geometry.
        width: root.idleHitWidth
        height: root.idleHitHeight

        x: (root.width - width) / 2
        y: -root.settings.hoverAreaPaddingY

        enabled: root.contentMode === "idle"

        opacity: root.contentMode === "idle" ? 1 : 0

        onActivated: root.openModules()

        onDashboardRequested: root.moduleRequested("dashboard")

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                settings: root.settings
                channel: "popup-reveal"
            }
        }
    }

    // =================================
    // SYSTEM TRAY PILL
    // =================================

    SystemTrayPill {
        id: systemTrayPill

        settings: root.settings
        panelWindow: root.panelWindow

        moduleOpen: root.moduleOpen

        systemTrayReady: root.systemTrayReady

        // Follow the actual rendered Idle surface.
        x:
            surface.x
            - root.settings.systemTrayGap
            - width

        // Keep the top edge aligned with Idle.
        y: surface.y
    }

    // =================================
    // NOTIFICATION CENTRE PILL
    // =================================

    NotificationCentrePill {
        id: notificationCentrePill

        settings: root.settings
        manager: root.notificationManager

        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        // Separate pill on the right of Idle.
        x:
            surface.x
            + surface.width
            + root.settings.notificationCentreGap

        // Align with the top edge of Idle.
        y: surface.y

        onActivated:
            root.toggleNotificationCentrePopup()

        onClearAllRequested:
            root.clearAllNotifications()
    }

    // =================================
    // PILL MODULE CONTENT VIEWPORT
    // =================================

    Item {
        id: moduleViewport

        visible: root.moduleOpen

        width: root.moduleContentWidth
        height: root.settings.moduleHeight

        x: surface.x + (surface.width - width) / 2
        y: 0

        clip: true
        z: 2

        // Detect pointer across the entire PillModule viewport.
    HoverHandler {
        id: moduleViewportHover

        enabled: root.moduleOpen

        blocking: false
    }
        
        PillModule {
            id: pillModule

            settings: root.settings
            timeSource: systemClock
            inputManager: root.inputManager
            activeModuleId: root.activeModuleId

            x: 0
            y: 0

            width: parent.width
            height: parent.height

            enabled: root.moduleOpen

            // Follow the exact surface morph progress.
            opacity: morphController.moduleRevealProgress

            // Subtle scale reveal.
            scale:
                root.settings.motion.pill.resolvedRevealStartScale
                + (
                    1.0
                    - root.settings.motion.pill.resolvedRevealStartScale
                ) * morphController.moduleRevealProgress

            transformOrigin: Item.Center

            // Small vertical movement synchronized with morph.
            transform: Translate {
                y:
                    root.settings.motion.pill.resolvedRevealDistance
                    * (1.0 - morphController.moduleRevealProgress)
            }

            onModuleRequested: (requestedId) =>
                root.moduleRequested(requestedId)
        }
    }

    IslandPopupLayer {
        id: popupLayer

        anchors.fill: parent
        z: 3

        controller: root
        surfaceItem: surface
    }

    // =================================
    // NOTIFICATION CENTRE
    // =================================

    function toggleNotificationCentrePopup() {
        if (
            root.moduleOpen
            || !root.notificationManager.hasNotifications
        ) {
            return
        }

        if (notificationCentrePopupOpen) {
            closeNotificationCentrePopup()
            } else {

            // Cancel any pending close fallback.
            notificationPopupCloseFallback.stop()

            // Hide notification banner.
            notificationManager.closeBanner()

            notificationCentrePopupClosing = false
            notificationCentrePopupOpen = true
        }
    }

    function closeNotificationCentrePopup() {

        if (!notificationCentrePopupOpen)
            return

        notificationCentrePopupOpen = false
        notificationCentrePopupClosing = true

        // Safety fallback in case animation completion
        // is interrupted or never delivered.
        notificationPopupCloseFallback.restart()
    }

    function finishNotificationCentrePopupClose() {

        notificationPopupCloseFallback.stop()

        notificationCentrePopupClosing = false
    }

    function clearAllNotifications() {
        closeNotificationCentrePopup()
        notificationManager.clearAll()
    }

    // =================================
    // RESET POPUP CLOSING STATES
    // =================================

    function resetPopupClosingStates() {

        calendarClosing = false
        weatherClosing = false
        powerClosing = false
        inputClosing = false
        controlCentreClosing = false

        dashboardClosing = false
        spotlightClosing = false
    }
    
    function openModules() {
        if (moduleOpen)
            return

        closeTimer.stop()

        contentMode = "transition"
        moduleOpen = true

        morphController.scheduleSurfaceSync()
    }

    function closeModules() {
        if (!moduleOpen)
            return

        // Reveal Idle as soon as the surface starts collapsing.
        contentMode = "idle"

        moduleOpen = false

        morphController.scheduleSurfaceSync()
    }


        Connections {
        target: root.notificationManager

        function onHasNotificationsChanged() {
            if (!root.notificationManager.hasNotifications)
                root.closeNotificationCentrePopup()
        }
    }
    // =================================
    // AUTOMATIC SYNCHRONIZATION
    // =================================

    onTargetSurfaceWidthChanged: morphController.scheduleSurfaceSync()

    onTargetSurfaceHeightChanged: morphController.scheduleSurfaceSync()
    
    onTargetSurfaceRadiusChanged: morphController.scheduleSurfaceSync()

    onModuleOpenChanged: {
        if (moduleOpen) {
            // Hide tray immediately when PillModule opens.
            systemTrayReady = false
            systemTrayRevealPending = false
        } else if (!systemTrayReady) {
            // Wait for the return morph to approach completion.
            systemTrayRevealPending = true
            closeNotificationCentrePopup()
        }

        morphController.scheduleSurfaceSync()
    }

    onIdleHoveredChanged:
        morphController.scheduleSurfaceSync()

    // =================================
    // UNIFIED POINTER TIMER
    // =================================

    onPointerWithinInteractiveAreaChanged: {

        // Never collapse while Idle is active
        // or a popup remains open.
        if (
            !moduleOpen
            || dashboardPopupOpen
            || spotlightPopupOpen
            || calendarPopupOpen
            || weatherPopupOpen
            || powerPopupOpen
            || inputPopupOpen
            || controlCentrePopupOpen
        ) {
            closeTimer.stop()
            return
        }

        // Pointer is still inside the Island.
        if (pointerWithinInteractiveArea) {
            closeTimer.stop()
        } else {
            // Start delayed collapse only after
            // leaving all interaction areas.
            closeTimer.restart()
        }
    }

    onCalendarPopupOpenChanged: {
        if (calendarPopupOpen) {
            calendarClosing = false
            weatherClosing = false
            inputClosing = false
            controlCentreClosing = false
            closeTimer.stop()
        } else if (moduleOpen) {
            calendarClosing = true

            if (!root.pointerWithinInteractiveArea)
                closeTimer.restart()
        }
    }

    onWeatherPopupOpenChanged: {
        if (weatherPopupOpen) {
            weatherClosing = false
            calendarClosing = false
            inputClosing = false
            controlCentreClosing = false
            closeTimer.stop()
        } else if (moduleOpen) {
            weatherClosing = true

            if (!root.pointerWithinInteractiveArea)
                closeTimer.restart()
        }
    }

    onPowerPopupOpenChanged: {
        if (powerPopupOpen) {
            powerClosing = false
            calendarClosing = false
            weatherClosing = false
            inputClosing = false
            controlCentreClosing = false
            closeTimer.stop()
        } else if (moduleOpen) {
            powerClosing = true

            if (!root.pointerWithinInteractiveArea)
                closeTimer.restart()
        }
    }

   
    onInputPopupOpenChanged: {
        if (inputPopupOpen) {
            inputClosing = false
            calendarClosing = false
            weatherClosing = false
            powerClosing = false
            controlCentreClosing = false

            closeTimer.stop()
        } else if (moduleOpen) {
            inputClosing = true

            if (!root.pointerWithinInteractiveArea)
                closeTimer.restart()
        }
    }

    // =================================
    // DASHBOARD LIFECYCLE
    // =================================

    onDashboardPopupOpenChanged: {

        if (dashboardPopupOpen) {

            dashboardClosing = false
            spotlightClosing = false

            calendarClosing = false
            weatherClosing = false
            powerClosing = false
            inputClosing = false
            controlCentreClosing = false

            closeTimer.stop()

        } else if (moduleOpen) {

            dashboardClosing = true

            if (!root.pointerWithinInteractiveArea)
                closeTimer.restart()
        }
    }

    // =================================
    // SPOTLIGHT LIFECYCLE
    // =================================

    onSpotlightPopupOpenChanged: {

        if (spotlightPopupOpen) {

            spotlightClosing = false
            dashboardClosing = false

            calendarClosing = false
            weatherClosing = false
            powerClosing = false
            inputClosing = false
            controlCentreClosing = false

            closeTimer.stop()

        } else if (moduleOpen) {

            spotlightClosing = true

            if (!root.pointerWithinInteractiveArea)
                closeTimer.restart()
        }
    }

    // ========================
    // CONTROL CENTRE LIFECYCLE
    // ========================
    onControlCentrePopupOpenChanged: {
        if (controlCentrePopupOpen) {
            controlCentreClosing = false
            calendarClosing = false
            weatherClosing = false
            powerClosing = false
            inputClosing = false

            closeTimer.stop()
        } else if (moduleOpen) {
            controlCentreClosing = true

            if (!root.pointerWithinInteractiveArea)
                closeTimer.restart()
        }
    }


    // =================================
    // MORPH ANIMATION
    // =================================

    IslandMorphController {
        id: morphController

        island: root
        surfaceItem: surface
    }

    Connections {
        target: morphController

        function onSurfaceMorphFinished() {
            root.surfaceMorphFinished()
        }
    }

    // =================================
    // NOTIFICATION POPUP CLOSE SAFETY
    // =================================

    Timer {
        id: notificationPopupCloseFallback

        interval:
            root.settings.motion.popup.transitionDuration + 100

        repeat: false

        onTriggered: {

            if (
                !root.notificationCentrePopupOpen
                && root.notificationCentrePopupClosing
            ) {
                console.warn(
                    "[NotificationCentre]",
                    "Close animation fallback activated."
                )

                root.finishNotificationCentrePopupClose()
            }
        }
    }

    // =================================
    // DELAYED COLLAPSE
    // =================================

    Timer {
        id: closeTimer

        interval: root.settings.moduleCloseDelay
        repeat: false

        onTriggered: {
            if (
                !root.pointerWithinInteractiveArea
                && !root.dashboardPopupOpen
                && !root.spotlightPopupOpen
                && !root.calendarPopupOpen
                && !root.weatherPopupOpen
                && !root.powerPopupOpen
                && !root.inputPopupOpen
                && !root.controlCentrePopupOpen
            ) {
                root.closeModules()
            }
        }
    }

    // =================================
    // INITIALIZATION
    // =================================

    Component.onCompleted: {
        morphController.morphFromWidth = targetSurfaceWidth
        morphController.morphToWidth = targetSurfaceWidth

        morphController.morphFromHeight = targetSurfaceHeight
        morphController.morphToHeight = targetSurfaceHeight

        morphController.morphFromRadius = targetSurfaceRadius
        morphController.morphToRadius = targetSurfaceRadius

        morphController.morphProgress = 1

        contentMode = "idle"

        surfaceSyncReady = true
    }
}
