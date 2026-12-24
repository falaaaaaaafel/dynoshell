import Quickshell
import QtQuick
import "idle"
import "pill"
import "animations"
import "island"
import "tray"
import "notifications"
import "media"
import "theme"
import "data/TrayMenu.js" as TrayMenuLogic

Item {
    id: root

    // ===============================
    // PROPERTY
    //================================

    required property var settings
    required property var powerManager
    required property var inputManager
    required property var weatherManager
    // World clocks' offsets for the calendar (TimeDateManager), or null.
    property var timeDateManager: null
    property var reminderManager: null
    required property var controlCentreService
    required property var notificationManager
    required property var systemInfoManager
    // R54: an update is ready; the dashboard's Settings button shows a dot.
    property bool updateAttention: false
    required property var commandManager
    required property var applicationManager

    // Optional: level HUD / mini media state (IdleTransientManager).
    property var idleTransient: null
    // AlarmManager: the clock pill's timer, stopwatch and ringing alarm.
    property var alarmManager: null

    // Privacy dots: an app uses the microphone; the screen is being recorded.
    property bool microphoneInUse: false
    property bool screenRecording: false

    // Workspaces for the pill module (WorkspaceManager.items / shown) and the
    // number of the workspace just switched to: while it is set, the resting
    // island turns into a circle that shows it.
    property var workspaceItems: []
    property bool workspacesShown: false
    property string workspaceBadge: ""

    signal workspaceRequested(int workspaceId)

    // For the window pill (R71): WindowManager and WindowModeManager.
    property var windowManager: null
    property var windowModes: null

    // The menu under a part of that pill, at a point of this item.
    signal windowMenuRequested(string kind, string address, real x, real y)
    signal windowRestoreRequested(string address)

    readonly property bool workspaceBadgeShown:
        settings.workspaceBadgeEnabled && workspaceBadge !== "" && !moduleOpen && !bannerShown

    // The circle is as tall as the resting island (not the hovered one).
    readonly property real workspaceBadgeSize: Math.round(settings.restingHeight)

    // One digit sits in a circle; two or more in a capsule as tall as the
    // circle, with the same air left and right as a single digit has.
    TextMetrics {
        id: badgeMetrics
        font.family: root.settings.fontFamily
        font.pixelSize: Math.round(root.settings.pillHeight * 0.5)
        font.weight: Font.DemiBold
        text: root.workspaceBadge
    }

    readonly property real workspaceBadgeWidth:
        workspaceBadge.length <= 1
        ? workspaceBadgeSize
        : Math.max(workspaceBadgeSize,
            Math.round(badgeMetrics.tightBoundingRect.width + workspaceBadgeSize * 0.7))

    // "hud" while a level change is shown, otherwise "".
    readonly property string idleTransientMode: idleTransient ? idleTransient.mode : ""

    signal moduleRequested(string moduleId)
    signal surfaceMorphFinished()

    // =================================
    // STATE
    // =================================

    property bool moduleOpen: false
    property bool systemTrayReady: true
    property bool systemTrayRevealPending: false

    // The notification centre opens out of the island like every popup.
    property bool notificationsPopupOpen: false
    property bool notificationsClosing: false

    // A new notification: the resting island grows into a banner card.
    readonly property var bannerNotification: notificationManager ? notificationManager.bannerNotification : null

    readonly property bool bannerShown:
        !moduleOpen
        && notificationManager !== null
        && notificationManager.bannerVisible === true
        && bannerNotification !== null

    readonly property real bannerTargetHeight: banner.bannerHeight

    property alias bannerInputRegion: banner
    readonly property alias bannerItem: banner

    property string contentMode: "idle"

    property bool controlCentrePopupOpen: false
    property bool controlCentreClosing: false

    readonly property bool wifiPasswordDialogOpen:
    popupLayer.wifiPasswordDialogOpen

    readonly property bool calendarEditorOpen: popupLayer.calendarEditorOpen

    function closeCalendarEditor() {
        popupLayer.closeCalendarEditor()
    }

    property bool surfaceSyncReady: false

    property bool calendarClosing: false

    // Calendar state
    property bool calendarPopupOpen: false

    // Exposed input regions for shell.qml.
    property alias surfaceInputRegion: surface

    // Only expose the actual interactive Idle hover area.
    property alias idleHoverInputRegion: idle.hoverInputRegion

    property alias systemTrayInputRegion:
    systemTrayPill

    // The themed menu of a tray icon.
    property alias trayMenuInputRegion: trayMenu
    readonly property alias trayMenuItem: trayMenu
    readonly property bool trayMenuOpen: trayMenu.open

    function closeTrayMenu() {
        trayMenu.close()
    }

    readonly property bool systemTrayHasItems: systemTrayPill.hasItems

    property alias notificationCentreInputRegion: notificationCentrePill

    // The workspace pill left of the resting island.
    readonly property alias workspacePillItem: workspacePill
    readonly property bool workspacePillShown: workspacePill.enabled

    // The window pill, between that one and the island.
    readonly property alias windowPillItem: windowPill
    readonly property bool windowPillShown: windowPill.enabled

    // The clock pill (timer, stopwatch, ringing alarm) right of the resting island.
    readonly property alias clockPillItem: clockPill
    readonly property bool clockPillShown: clockPill.enabled
    readonly property real clockPillWidth: clockPill.width

    // The waveform pill right of the resting island (right of the clock pill).
    readonly property alias waveformPillItem: waveformPill
    readonly property bool waveformPillShown: waveformPill.enabled

    readonly property bool notificationCentreHasNotifications: notificationCentrePill.hasNotifications

    property alias moduleHoverInputRegion: hoverLayer.moduleInputRegion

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
    // POPUP STATE AGGREGATES
    // =================================

    // At most one popup is open at a time (shell.qml routes a single
    // activePopup); a popup that was just closed stays "closing" until
    // the surface morph settles.

    readonly property bool anyPopupOpen:
        dashboardPopupOpen
        || spotlightPopupOpen
        || calendarPopupOpen
        || weatherPopupOpen
        || powerPopupOpen
        || inputPopupOpen
        || controlCentrePopupOpen
        || notificationsPopupOpen

    readonly property bool anyPopupClosing:
        dashboardClosing
        || spotlightClosing
        || calendarClosing
        || weatherClosing
        || powerClosing
        || inputClosing
        || controlCentreClosing
        || notificationsClosing

    // The expanded Surface is needed for pointer input
    // only while a popup is opening, active or closing.
    readonly property bool popupSurfaceInputActive: anyPopupOpen || anyPopupClosing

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

    readonly property bool pointerWithinInteractiveArea:
        hoverLayer.hovered
        || (moduleOpen && moduleViewportHover.hovered)

    // Dedicated, stable Idle hover detection.
    readonly property bool idleHovered: idle.hovered

    // =================================
    // TARGET GEOMETRY
    // =================================

    readonly property real idleTargetWidth:
        bannerShown
        ? settings.notificationBannerWidth
        : workspaceBadgeShown
        ? workspaceBadgeWidth
        : idleTransientMode === "hud"
        ? Math.max(settings.idleHudWidth, idle.compactWidth)
        : idleHovered
        ? idle.expandedWidth
        : idle.compactWidth

    readonly property real idleTargetHeight:
        bannerShown
        ? bannerTargetHeight
        : workspaceBadgeShown
        ? workspaceBadgeSize
        : idleTransientMode === "hud"
        ? settings.restingHeight
        : idleHovered
        ? settings.hoveredHeight
        : settings.restingHeight

    
    // =================================
    // ACTIVE POPUP SPEC
    // =================================

    // Geometry contract of the popup that is currently open, or null while
    // none is. Every popup supplies the same four numbers, so the surface
    // width, height and radius below do not need a branch per popup:
    //   contentWidth - natural width of the popup content
    //   outerInset   - equal margin between popup and surface edge
    //   height       - surface height while the popup is open
    //   radius       - popup corner radius setting (0 = plain pill radius)
    readonly property var activePopupSpec: {
        if (dashboardPopupOpen) {
            return {
                contentWidth: settings.dashboardPopupWidth,
                outerInset: settings.dashboardPopupOuterInset,
                height: dashboardExpandedHeight,
                radius: settings.dashboardPopupRadius
            }
        }

        if (spotlightPopupOpen) {
            return {
                contentWidth: spotlightPopupViewportWidth,
                outerInset: settings.spotlightPopupOuterInset,
                height: spotlightExpandedHeight,
                radius: settings.spotlightPopupRadius
            }
        }

        if (controlCentrePopupOpen) {
            return {
                contentWidth: settings.controlCentreWidth,
                outerInset: settings.controlCentreOuterInset,
                height: controlCentreExpandedHeight,
                radius: settings.controlCentreRadius
            }
        }

        if (calendarPopupOpen) {
            return {
                contentWidth: settings.calendarPopupWidth,
                outerInset: settings.calendarPopupOuterInset,
                height: calendarExpandedHeight,
                radius: settings.calendarPopupRadius
            }
        }

        if (weatherPopupOpen) {
            return {
                contentWidth: settings.weatherPopupWidth,
                outerInset: settings.weatherPopupOuterInset,
                height: weatherExpandedHeight,
                radius: settings.weatherPopupRadius
            }
        }

        if (powerPopupOpen) {
            return {
                contentWidth: settings.powerPopupWidth,
                outerInset: settings.powerPopupOuterInset,
                height: powerExpandedHeight,
                radius: settings.powerPopupRadius
            }
        }

        if (inputPopupOpen) {
            return {
                contentWidth: settings.inputPopupWidth,
                outerInset: settings.inputPopupOuterInset,
                height: inputExpandedHeight,
                radius: settings.inputPopupRadius
            }
        }

        if (notificationsPopupOpen) {
            return {
                contentWidth: settings.notificationsPopupWidth,
                outerInset: settings.notificationsPopupOuterInset,
                height: notificationsExpandedHeight,
                radius: settings.notificationsPopupRadius
            }
        }

        return null
    }

    readonly property real activePopupContentWidth: activePopupSpec ? activePopupSpec.contentWidth : 0

    readonly property real activePopupOuterInset: activePopupSpec ? activePopupSpec.outerInset : 0

    // Natural content width or popup width,
    // whichever is larger.
    readonly property real moduleContentWidth: Math.max(pillModule.implicitWidth, activePopupContentWidth)

    // Shared surface always includes equal
    // horizontal margins around its content.
    readonly property real targetSurfaceWidth:
        moduleOpen
        ? moduleContentWidth
            + activePopupOuterInset * 2
        : idleTargetWidth

    // =================================
    // LOW SCREENS
    // =================================

    // How high the screen is (logical pixels); 0 while not known.
    property real screenHeight: 0

    // A popup that is higher than the screen has room for is drawn smaller, so
    // that nothing of it is cut off (R75): a laptop of 1366 x 768, or a scale of
    // 150 %, has less than the Control Centre needs. 1 everywhere else.
    function popupFit(popupHeight, gap, outerInset) {
        if (screenHeight <= 0 || popupHeight <= 0)
            return 1

        const room = screenHeight - settings.islandTop - settings.moduleHeight - gap - outerInset - 8

        return Math.max(0.5, Math.min(1, room / popupHeight))
    }

    readonly property real dashboardFit: popupFit(settings.dashboardPopupHeight, settings.dashboardPopupGap, dashboardPopupSideInset)
    readonly property real spotlightFit: popupFit(settings.spotlightPopupHeight, settings.spotlightPopupGap, spotlightPopupSideInset)
    readonly property real calendarFit: popupFit(settings.calendarPopupHeight, settings.calendarPopupGap, calendarPopupSideInset)
    readonly property real weatherFit: popupFit(settings.weatherPopupHeight, settings.weatherPopupGap, weatherPopupSideInset)
    readonly property real powerFit: popupFit(settings.powerPopupHeight, settings.powerPopupGap, powerPopupSideInset)
    readonly property real inputFit: popupFit(settings.inputPopupHeight, settings.inputPopupGap, inputPopupSideInset)
    readonly property real controlCentreFit: popupFit(popupLayer.controlCentreContentTargetHeight, settings.controlCentreGap, settings.controlCentreOuterInset)
    readonly property real notificationsFit: popupFit(popupLayer.notificationsContentHeight, settings.notificationsPopupGap, settings.notificationsPopupOuterInset)

    // =================================
    // SYSTEM DASHBOARD GEOMETRY
    // =================================

    readonly property real dashboardPopupViewportWidth: Math.max(settings.dashboardPopupWidth, pillModule.implicitWidth)

    // Stable vertical/bottom inset.
    readonly property real dashboardPopupSideInset: settings.dashboardPopupOuterInset

    // Horizontal inset follows the actual rendered surface.
    readonly property real dashboardPopupHorizontalInset: Math.max(0, (surface.width - dashboardPopupViewportWidth) / 2)

    readonly property real dashboardExpandedHeight:
        settings.moduleHeight
        + settings.dashboardPopupGap
        + settings.dashboardPopupHeight * dashboardFit
        + dashboardPopupSideInset

    // =================================
    // SPOTLIGHT GEOMETRY
    // =================================

   readonly property real spotlightPopupViewportWidth:
        settings.spotlightPopupMatchModuleWidth
        ? pillModule.implicitWidth
        : Math.max(settings.spotlightPopupWidth, pillModule.implicitWidth)

    readonly property real spotlightPopupSideInset: settings.spotlightPopupOuterInset

    readonly property real spotlightPopupHorizontalInset: Math.max(0, (surface.width - spotlightPopupViewportWidth) / 2)

    readonly property real spotlightExpandedHeight:
        settings.moduleHeight
        + settings.spotlightPopupGap
        + settings.spotlightPopupHeight * spotlightFit
        + spotlightPopupSideInset
    
    // =================================
    // CALENDAR GEOMETRY
    // =================================

    readonly property real calendarViewportWidth: Math.max(settings.calendarPopupWidth, pillModule.implicitWidth)

    // Stable bottom inset for the entire popup lifecycle.
    readonly property real calendarPopupSideInset: settings.calendarPopupOuterInset

    // Actual horizontal inset follows the animated surface.
    readonly property real calendarPopupHorizontalInset: Math.max(0, (surface.width - calendarViewportWidth) / 2)

    readonly property real calendarExpandedHeight:
        settings.moduleHeight
        + settings.calendarPopupGap
        + settings.calendarPopupHeight * calendarFit
        + calendarPopupSideInset

    // =================================
    // WEATHER GEOMETRY
    // =================================

    readonly property real weatherPopupViewportWidth:
    Math.max(settings.weatherPopupWidth, pillModule.implicitWidth)

    readonly property real weatherPopupSideInset: settings.weatherPopupOuterInset

    readonly property real weatherPopupHorizontalInset: Math.max(0, (surface.width - weatherPopupViewportWidth) / 2)

    readonly property real weatherExpandedHeight:
        settings.moduleHeight
        + settings.weatherPopupGap
        + settings.weatherPopupHeight * weatherFit
        + weatherPopupSideInset

    // =================================
    // POWER GEOMETRY
    // =================================
    readonly property real powerPopupViewportWidth: Math.max(settings.powerPopupWidth, pillModule.implicitWidth)

    readonly property real powerPopupSideInset:
    settings.powerPopupOuterInset

    readonly property real powerPopupHorizontalInset: Math.max(0, (surface.width - powerPopupViewportWidth) / 2)

    readonly property real powerExpandedHeight:
        settings.moduleHeight
        + settings.powerPopupGap
        + settings.powerPopupHeight * powerFit
        + powerPopupSideInset

    // =================================
    // INPUT POPUP GEOMETRY
    // =================================
    readonly property real inputPopupViewportWidth: Math.max(settings.inputPopupWidth, pillModule.implicitWidth)

    readonly property real inputPopupSideInset:
    settings.inputPopupOuterInset

    readonly property real inputPopupHorizontalInset: Math.max(0, (surface.width - inputPopupViewportWidth) / 2)

    readonly property real inputExpandedHeight:
        settings.moduleHeight
        + settings.inputPopupGap
        + settings.inputPopupHeight * inputFit
        + inputPopupSideInset   

    // =================================
    // CONTROL CENTRE GEOMETRY
    // =================================

    readonly property real controlCentreViewportWidth: Math.max(settings.controlCentreWidth, pillModule.implicitWidth)

    readonly property real controlCentreExpandedHeight:
        settings.moduleHeight
        + settings.controlCentreGap
        + popupLayer.controlCentreContentTargetHeight * controlCentreFit
        + settings.controlCentreOuterInset

    readonly property real controlCentreMaximumHeight:
        settings.controlCentreHeight
        + settings.controlCentrePowerActionSize
        + settings.controlCentreSectionSpacing
        + settings.controlCentreConnectivityDetailsHeight
        + settings.controlCentreSectionSpacing

    // =================================
    // NOTIFICATION CENTRE GEOMETRY
    // =================================

    readonly property real notificationsViewportWidth:
        Math.max(settings.notificationsPopupWidth, pillModule.implicitWidth)

    readonly property real notificationsPopupHorizontalInset:
        Math.max(0, (surface.width - notificationsViewportWidth) / 2)

    readonly property real notificationsExpandedHeight:
        settings.moduleHeight
        + settings.notificationsPopupGap
        + popupLayer.notificationsContentHeight * notificationsFit
        + settings.notificationsPopupOuterInset

    // Surface height
    readonly property real targetSurfaceHeight:
        moduleOpen
        ? (activePopupSpec ? activePopupSpec.height : settings.moduleHeight)
        : idleTargetHeight

    // =================================
    // TARGET SURFACE CORNER RADIUS
    // =================================

    readonly property real targetSurfaceRadius: {

        const targetWidth = Math.max(0, root.targetSurfaceWidth)

        const targetHeight = Math.max(0, root.targetSurfaceHeight)

        const popupRadius = root.moduleOpen && root.activePopupSpec ? root.activePopupSpec.radius : 0

        // Popup surface radius.
        if (popupRadius > 0) {
            return root.settings.concentricRadius(popupRadius * root.settings.popupCornerScale, 0, targetWidth, targetHeight)
        }

        // Banner: a rounded card, concentric with the application icon.
        if (root.bannerShown)
            return Math.min(root.settings.notificationBannerRadius * root.settings.popupCornerScale, targetHeight / 2, targetWidth / 2)

        // Workspace badge: a circle.
        if (!root.moduleOpen && root.workspaceBadgeShown)
            return Math.min(targetWidth, targetHeight) / 2

        // Hovered idle surface: a rounded rectangle, concentric with the cover
        // (or the header row without media).
        if (
            !root.moduleOpen
            && root.idleHovered
            && root.idleTransientMode === ""
        ) {
            return root.settings.hoverSurfaceRadius(
                root.idleTransient && root.idleTransient.mediaVisible,
                targetWidth,
                targetHeight
            )
        }

        // A resting notch has the corners of the pills beside it.
        if (!root.moduleOpen && root.settings.notch)
            return root.settings.pillHeight * root.settings.pillRadiusRatio

        // Compact / module surface radius.
        return Math.max(0, Math.min(targetHeight * root.settings.pillRadiusRatio, targetHeight / 2, targetWidth / 2))
    }

    // Expose the radius currently rendered by the morph controller.
    readonly property real surfaceCornerRadius: morphController.surfaceRadius
        
    // =================================
    // INTERACTION GEOMETRY
    // =================================

    readonly property real idleHitWidth: idle.expandedWidth + settings.hoverAreaPaddingX * 2

   readonly property real idleHitHeight: settings.hoveredHeight + settings.hoverAreaPaddingY * 2

    readonly property real moduleHitWidth: pillModule.implicitWidth + settings.hoverAreaPaddingX * 2

    readonly property real moduleHitHeight: settings.moduleHeight + settings.hoverAreaPaddingY

    
    // =================================
    // STABLE ROOT SIZE
    // =================================

    function expandedSurfaceWidth(contentWidth, outerInset) {
        return Math.max(pillModule.implicitWidth, contentWidth) + Math.max(0, outerInset) * 2
    }

    // Static sizing of every popup. The window reserves the largest of
    // them up front, so opening a popup never resizes the window.
    readonly property var popupReservations: [
        {
            width: settings.dashboardPopupWidth,
            height: settings.dashboardPopupHeight,
            gap: settings.dashboardPopupGap,
            outerInset: settings.dashboardPopupOuterInset
        },
        {
            width: settings.spotlightPopupWidth,
            height: settings.spotlightPopupHeight,
            gap: settings.spotlightPopupGap,
            outerInset: settings.spotlightPopupOuterInset
        },
        {
            width: settings.calendarPopupWidth,
            height: settings.calendarPopupHeight,
            gap: settings.calendarPopupGap,
            outerInset: settings.calendarPopupOuterInset
        },
        {
            width: settings.weatherPopupWidth,
            height: settings.weatherPopupHeight,
            gap: settings.weatherPopupGap,
            outerInset: settings.weatherPopupOuterInset
        },
        {
            width: settings.powerPopupWidth,
            height: settings.powerPopupHeight,
            gap: settings.powerPopupGap,
            outerInset: settings.powerPopupOuterInset
        },
        {
            width: settings.inputPopupWidth,
            height: settings.inputPopupHeight,
            gap: settings.inputPopupGap,
            outerInset: settings.inputPopupOuterInset
        },
        {
            width: settings.controlCentreWidth,
            height: controlCentreMaximumHeight,
            gap: settings.controlCentreGap,
            outerInset: settings.controlCentreOuterInset
        },
        {
            width: settings.notificationsPopupWidth,
            height: popupLayer.notificationsMaximumHeight,
            gap: settings.notificationsPopupGap,
            outerInset: settings.notificationsPopupOuterInset
        }
    ]

    readonly property real reservedSurfaceWidth:
        popupReservations.reduce(
            (widest, popup) => Math.max(widest, expandedSurfaceWidth(popup.width, popup.outerInset)),
            Math.max(pillModule.implicitWidth, settings.notificationBannerWidth)
        )

    implicitWidth: Math.max(idleHitWidth, moduleHitWidth, reservedSurfaceWidth + settings.hoverAreaPaddingX * 2)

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
            + popupHeight * popupFit(popupHeight, popupGap, Math.max(0, outerInset))
            + Math.max(0, outerInset)
    }

    readonly property real reservedIslandHeight:
        popupReservations.reduce(
            (tallest, popup) => Math.max(tallest, popupReservationHeight(popup.height, popup.gap, popup.outerInset)),
            Math.max(idleHitHeight, moduleHitHeight, banner.maximumHeight)
        ) + settings.hoverAreaPaddingY

    implicitHeight: reservedIslandHeight

    width: implicitWidth
    height: implicitHeight

    // =================================
    // SHARED CLOCK
    // =================================

    SystemClock {
        id: systemClock
        // Every second only when the Island shows seconds.
        precision: root.settings.clockShowSeconds ? SystemClock.Seconds : SystemClock.Minutes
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

        x: surface.x
        y: surface.y - surface.shadowRise

        width: surface.width
        height: surface.height + surface.shadowRise

        z: 0

        shadowSettings: root.settings.shadowSettings

        cornerRadius: surface.roundRadius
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

    // Settings > Accessibility > Hearing (R53): a new notification makes the
    // Island's edge flash twice in the accent colour, then it rests. Only an
    // outline over the surface; nothing moves, so it is also used with
    // reduced motion.
    SmoothRectangle {
        id: visualAlert

        objectName: "visualAlert"
        z: 4

        x: surface.x
        y: surface.y
        width: surface.width
        height: surface.height
        radius: surface.radius
        smoothness: surface.smoothness
        hang: surface.hang

        color: "transparent"
        border.width: 3
        border.color: root.settings.popupColors.common.accent
        opacity: 0
        visible: opacity > 0

        SequentialAnimation {
            id: visualAlertFlash

            loops: 2

            NumberAnimation { target: visualAlert; property: "opacity"; to: 1; duration: 140; easing.type: Easing.OutCubic }
            NumberAnimation { target: visualAlert; property: "opacity"; to: 0; duration: 320; easing.type: Easing.OutCubic }
        }
    }

    // How many times the edge has flashed (read by the tests).
    property int visualAlertCount: 0
    readonly property real visualAlertOpacity: visualAlert.opacity

    onBannerNotificationChanged: {
        if (root.bannerNotification !== null && root.settings.visualAlert) {
            root.visualAlertCount++
            visualAlertFlash.restart()
        }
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
        surfaceWidth: morphController.surfaceWidth
        liveState: root.idleTransient
        chargeMode: root.powerManager && root.settings.chargeIndicatorEnabled ? root.powerManager.chargeMode : ""
        microphoneInUse: root.settings.privacyDotsEnabled && root.microphoneInUse
        screenRecording: root.settings.privacyDotsEnabled && root.screenRecording
        badgeText: root.workspaceBadgeShown ? root.workspaceBadge : ""
        contentHidden: root.bannerShown || banner.visible

        expanded: root.idleHovered
                // Keep Idle hover separate from the pill on its left (the
                // workspaces, or else the System Tray).
                hoverLeftInset:
                    windowPill.enabled
                    ? Math.max(0, windowPill.x + windowPill.width - idle.x)
                    : workspacePill.enabled
                    ? Math.max(0, workspacePill.x + workspacePill.width - idle.x)
                    : systemTrayPill.hasItems
                    && systemTrayPill.enabled
                    ? Math.max(0, systemTrayPill.x + systemTrayPill.width - idle.x)
                    : 0

                // Keep Idle hover separate from the pill on its right (the
                // waveform, or else the notifications).
                hoverRightInset:
                    clockPill.enabled
                    ? Math.max(0, idle.x + idle.width - clockPill.x)
                    : waveformPill.enabled
                    ? Math.max(0, idle.x + idle.width - waveformPill.x)
                    : notificationCentrePill.hasNotifications
                    && notificationCentrePill.enabled
                    ? Math.max(0, idle.x + idle.width - notificationCentrePill.x)
                    : 0

        tapBlocked: systemTrayPill.pointerHovered
            || notificationCentrePill.pointerHovered
            || workspacePill.pointerHovered
            || windowPill.pointerHovered
            || waveformPill.pointerHovered
            || clockPill.pointerHovered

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
    // PLACE OF THE PILLS
    // =================================

    // The pills stand beside the resting island: at its top edge, or centred on
    // a notch, clear of its shoulders.
    readonly property real pillsY: surface.y + settings.pillInset
    readonly property real pillsLeftEnd: surface.x - surface.shoulder
    readonly property real pillsRightStart: surface.x + surface.width + surface.shoulder

    // =================================
    // WORKSPACE PILL
    // =================================

    WorkspacePill {
        id: workspacePill

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        items: root.workspaceItems
        shown: root.settings.workspacePillEnabled && root.workspacesShown

        // Left of Idle, or of the window pill; the System Tray goes left of it.
        x: (windowPill.enabled ? windowPill.x : root.pillsLeftEnd) - root.settings.systemTrayGap - width
        y: root.pillsY

        onWorkspaceRequested: workspaceId => root.workspaceRequested(workspaceId)
    }

    // =================================
    // WINDOW PILL
    // =================================

    WindowPill {
        id: windowPill

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        manager: root.windowManager
        modeManager: root.windowModes

        shown: root.settings.windowPillEnabled
        stateShown: root.settings.windowPillState
        layoutShown: root.settings.windowPillLayout
        modeShown: root.settings.windowPillMode
        minimisedShown: root.settings.windowPillMinimised

        // Directly left of Idle.
        x: root.pillsLeftEnd - root.settings.systemTrayGap - width
        y: root.pillsY

        onMenuRequested: (kind, address, item) => {
            const at = item.mapToItem(root, kind === "window" ? item.width / 2 + 10 : item.width / 2, item.height)
            root.windowMenuRequested(kind, address, at.x, at.y)
        }

        onRestoreRequested: address => root.windowRestoreRequested(address)
    }

    // =================================
    // SYSTEM TRAY PILL
    // =================================

    SystemTrayPill {
        id: systemTrayPill

        settings: root.settings

        moduleOpen: root.moduleOpen

        systemTrayReady: root.systemTrayReady

        // Follow the actual rendered Idle surface, left of the workspace
        // and window pills when they are shown.
        x: (workspacePill.enabled ? workspacePill.x : windowPill.enabled ? windowPill.x : root.pillsLeftEnd) - root.settings.systemTrayGap - width

        // Keep the top edge aligned with Idle.
        y: root.pillsY

        onMenuRequested: (menuHandle, anchorItem) => {
            if (trayMenu.open && trayMenu.menuHandle === menuHandle) {
                trayMenu.close()
                return
            }

            const corner = anchorItem.mapToItem(root, 0, anchorItem.height)
            const place = TrayMenuLogic.placeMenu(corner.x, corner.y, trayMenu.menuWidth, root.width, root.settings.systemTrayGap)
            trayMenu.x = place.x
            trayMenu.y = place.y
            trayMenu.openMenu(menuHandle)
        }
    }

    TrayMenu {
        id: trayMenu

        settings: root.settings
        z: 30

        onCloseRequested: trayMenu.close()
    }

    // =================================
    // WAVEFORM PILL
    // =================================

    ClockPill {
        id: clockPill

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady
        alarms: root.alarmManager

        // Directly right of Idle; the waveform pill goes right of it.
        x: root.pillsRightStart + root.settings.notificationCentreGap
        y: root.pillsY

        onActivated: root.moduleRequested("calendar-clock")
    }

    WaveformPill {
        id: waveformPill

        settings: root.settings
        moduleOpen: root.moduleOpen
        systemTrayReady: root.systemTrayReady

        mediaVisible: root.settings.waveformPillEnabled
            && !!root.idleTransient && root.idleTransient.mediaVisible
        mediaPlaying: !!root.idleTransient && root.idleTransient.mediaPlaying

        // Right of Idle (or of the clock pill); the notification pill goes right of it.
        x: (clockPill.enabled ? clockPill.x + clockPill.width : root.pillsRightStart)
            + root.settings.notificationCentreGap
        y: root.pillsY

        onActivated: root.moduleRequested("control-centre")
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

        // Separate pill on the right of Idle, right of the waveform pill
        // when that is shown.
        x:
            (waveformPill.enabled
                ? waveformPill.x + waveformPill.width
                : clockPill.enabled
                ? clockPill.x + clockPill.width
                : root.pillsRightStart)
            + root.settings.notificationCentreGap

        // Align with the top edge of Idle.
        y: root.pillsY

        onActivated: root.toggleNotificationCentrePopup()

        onClearAllRequested: root.clearAllNotifications()
    }

    // =================================
    // PILL MODULE CONTENT VIEWPORT
    // =================================

    // Exposed for the harness: the part of the module that is visible.
    readonly property alias moduleViewportItem: moduleViewport

    // The idle content, so tests can measure where its parts really sit.
    readonly property alias idleContentItem: idle.contentItem
    readonly property alias surfaceShapeItem: surface
    readonly property alias pillModuleItem: pillModule
    readonly property real moduleRevealOpacity: pillModule.opacity
    readonly property real surfaceMorphProgress: morphController.morphProgress

    Item {
        id: moduleViewport

        visible: root.moduleOpen

        // Clipped to what the surface covers right now, so the module never
        // shows outside the surface while it is still growing. The module
        // keeps its final layout and is centred on the surface.
        width: Math.min(root.moduleContentWidth, surface.width)
        height: Math.min(root.settings.moduleHeight, surface.height)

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
            powerManager: root.powerManager
            activeModuleId: root.activeModuleId

            mediaPresent: !!root.idleTransient && root.idleTransient.mediaVisible

            mediaPlaying: root.idleTransient ? root.idleTransient.mediaPlaying : false
            mediaArtUrl: root.idleTransient ? root.idleTransient.mediaArtUrl : ""

            microphoneInUse: root.settings.privacyDotsEnabled && root.microphoneInUse
            screenRecording: root.settings.privacyDotsEnabled && root.screenRecording

            width: root.moduleContentWidth
            height: root.settings.moduleHeight

            x: (parent.width - width) / 2
            y: (parent.height - height) / 2

            enabled: root.moduleOpen

            // Follow the exact surface morph progress.
            opacity: morphController.moduleRevealProgress

            // Subtle scale reveal.
            scale:
                root.settings.motion.pill.resolvedRevealStartScale
                + (1.0 - root.settings.motion.pill.resolvedRevealStartScale) * morphController.moduleRevealProgress

            transformOrigin: Item.Center

            // Small vertical movement synchronized with morph.
            transform: Translate {
                y: root.settings.motion.pill.resolvedRevealDistance * (1.0 - morphController.moduleRevealProgress)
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
    // NOTIFICATION BANNER
    // =================================

    IslandBanner {
        id: banner

        x: surface.x
        y: surface.y
        width: surface.width
        height: surface.height

        clip: true
        z: 3

        settings: root.settings
        notification: root.bannerNotification
        shown: root.bannerShown

        surfaceHeight: surface.height

        onOpenRequested: root.toggleNotificationCentrePopup()
        onCloseRequested: root.notificationManager.closeBanner()
        onActionRequested: (notificationId, actionKey) => {
            root.notificationManager.invokeAction(notificationId, actionKey)
            root.notificationManager.closeBanner()
        }
    }

    // =================================
    // NOTIFICATION CENTRE
    // =================================

    // The pill on the right of the island opens and closes the notification
    // centre; shell.qml routes it like every other popup.
    function toggleNotificationCentrePopup() {
        if (!notificationsPopupOpen && !notificationManager.hasNotifications)
            return

        if (!notificationsPopupOpen) {
            notificationManager.closeBanner()

            if (!moduleOpen)
                openModules()
        }

        moduleRequested("notifications")
    }

    function closeNotificationCentrePopup() {
        if (notificationsPopupOpen)
            moduleRequested("notifications")
    }

    function clearAllNotifications() {
        closeNotificationCentrePopup()
        notificationManager.clearAll()
    }

    // =================================
    // RESET POPUP CLOSING STATES
    // =================================

    // The popups, by the prefix of their <id>PopupOpen and <id>Closing properties.
    readonly property var popupIds: ["dashboard", "spotlight", "calendar", "weather", "power", "input", "controlCentre", "notifications"]

    // Ends every popup exit transition at once.
    function resetPopupClosingStates() {
        for (const id of popupIds)
            root[id + "Closing"] = false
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
            // Hide tray (and its menu) immediately when PillModule opens.
            trayMenu.close()
            systemTrayReady = false
            systemTrayRevealPending = false
        } else if (!systemTrayReady) {
            // Wait for the return morph to approach completion.
            systemTrayRevealPending = true
        }

        morphController.scheduleSurfaceSync()
    }

    onIdleHoveredChanged: morphController.scheduleSurfaceSync()

    // =================================
    // UNIFIED POINTER TIMER
    // =================================

    onPointerWithinInteractiveAreaChanged: {

        // Never collapse while Idle is active
        // or a popup remains open.
        if (!moduleOpen || anyPopupOpen) {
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

    // =================================
    // POPUP LIFECYCLE
    // =================================

    // Every popup follows the same lifecycle:
    //  - opening: retire every "closing" state (a newly opened popup
    //    always replaces the previous one at once) and keep the
    //    module open;
    //  - closing: mark that popup "closing" so its viewport can play
    //    the exit transition, and collapse the module after the usual
    //    delay when the pointer is outside the island.
    function popupOpenStateChanged(popupId, isOpen) {
        if (isOpen) {
            resetPopupClosingStates()
            closeTimer.stop()
            return
        }

        if (!moduleOpen)
            return

        markPopupClosing(popupId)

        if (!pointerWithinInteractiveArea)
            closeTimer.restart()
    }

    function markPopupClosing(popupId) {
        if (popupIds.indexOf(popupId) >= 0)
            root[popupId + "Closing"] = true
    }

    // Called when a morph settles: popups that are no longer open have
    // finished leaving, so their "closing" state ends.
    function clearSettledPopupClosingStates() {
        for (const id of popupIds)
            if (!root[id + "PopupOpen"])
                root[id + "Closing"] = false
    }

    onDashboardPopupOpenChanged: popupOpenStateChanged("dashboard", dashboardPopupOpen)

    onSpotlightPopupOpenChanged: popupOpenStateChanged("spotlight", spotlightPopupOpen)

    onCalendarPopupOpenChanged: popupOpenStateChanged("calendar", calendarPopupOpen)

    onWeatherPopupOpenChanged: popupOpenStateChanged("weather", weatherPopupOpen)

    onPowerPopupOpenChanged: popupOpenStateChanged("power", powerPopupOpen)

    onInputPopupOpenChanged: popupOpenStateChanged("input", inputPopupOpen)

    onControlCentrePopupOpenChanged: popupOpenStateChanged("controlCentre", controlCentrePopupOpen)

    onNotificationsPopupOpenChanged: popupOpenStateChanged("notifications", notificationsPopupOpen)

    onBannerShownChanged: morphController.scheduleSurfaceSync()
    onBannerTargetHeightChanged: morphController.scheduleSurfaceSync()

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
    // DELAYED COLLAPSE
    // =================================

    Timer {
        id: closeTimer

        interval: root.settings.moduleCloseDelay
        repeat: false

        onTriggered: {
            if (
                !root.pointerWithinInteractiveArea
                && !root.anyPopupOpen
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
