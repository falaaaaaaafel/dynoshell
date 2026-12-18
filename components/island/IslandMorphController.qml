import QtQuick
import "../animations"

Item {
    id: root

    signal surfaceMorphFinished()

    anchors.fill: parent

    required property var island
    required property var surfaceItem

    // =================================
    // MORPH STATE
    // =================================

    property real morphFromWidth: 0
    property real morphFromHeight: 0
    property real morphFromRadius: 0

    property real morphToWidth: 0
    property real morphToHeight: 0
    property real morphToRadius: 0

    property real morphProgress: 1
    onMorphProgressChanged: root.updateSystemTrayReveal()
    property bool morphReturningToCompact: false

    // =================================
    // RENDERED PROGRESS
    // =================================

    readonly property real renderedMorphProgress:
        morphReturningToCompact
        ? Math.max(
            0,
            Math.min(
                1 + island.settings.motion.morph.compactOvershootLimit,
                morphProgress
            )
        )
        : morphProgress

    // =================================
    // RENDERED CORNER RADIUS
    // =================================

    // Radius follows the existing morph timeline.
    // Clamp overshoot to avoid corner distortion.

    readonly property real renderedRadiusProgress:
        Math.max(
            0,
            Math.min(1, morphProgress)
        )

    readonly property real surfaceRadius:
        morphFromRadius
        + (
            morphToRadius - morphFromRadius
        ) * renderedRadiusProgress

    // =================================
    // MODULE CONTENT REVEAL
    // =================================

    readonly property real moduleRevealProgress: {
        if (!island.moduleOpen)
            return 0

        if (island.contentMode !== "transition")
            return 1
        if (
            island.dashboardPopupOpen
            || island.spotlightPopupOpen
            || island.calendarPopupOpen
            || island.weatherPopupOpen
            || island.powerPopupOpen
            || island.inputPopupOpen
            || island.controlCentrePopupOpen
        )
            return 1

        if (
            Math.abs(morphToWidth - island.moduleContentWidth) > 0.5
            || Math.abs(
                morphToHeight - island.settings.moduleHeight
            ) > 0.5
        )
            return 0

        return Math.max(
            0,
            Math.min(1, morphProgress)
        )
    }

    // =================================
    // SURFACE GEOMETRY
    // =================================

    readonly property real surfaceWidth:
        morphFromWidth
        + (morphToWidth - morphFromWidth)
        * renderedMorphProgress

    readonly property real surfaceHeight:
        morphFromHeight
        + (morphToHeight - morphFromHeight)
        * renderedMorphProgress

    // =================================
    // SYNCHRONIZATION
    // =================================

    function scheduleSurfaceSync() {
        if (!island.surfaceSyncReady)
            return

        Qt.callLater(root.startSurfaceMorph)
    }

    function surfaceMatchesTarget() {
        return (
            Math.abs(
                morphToWidth - island.targetSurfaceWidth
            ) <= 0.1
            &&
            Math.abs(
                morphToHeight - island.targetSurfaceHeight
            ) <= 0.1
            &&
            Math.abs(
                morphToRadius - island.targetSurfaceRadius
            ) <= 0.1
        )
    }

    // =================================
    // SYSTEM TRAY EARLY REVEAL
    // =================================

    function updateSystemTrayReveal() {
        if (
            !island.systemTrayRevealPending
            || island.moduleOpen
        )
            return

        if (
            morphProgress
            < island.settings.systemTrayRevealProgress
        )
            return

        // Begin revealing before the surface finishes morphing.
        island.systemTrayRevealPending = false
        island.systemTrayReady = true
    }

    // =================================
    // FINISH MORPH
    // =================================

    function finishSurfaceMorph() {
        if (!surfaceMatchesTarget()) {
            scheduleSurfaceSync()
            return
        }

        morphFromWidth = island.targetSurfaceWidth
        morphToWidth = island.targetSurfaceWidth

        morphFromHeight = island.targetSurfaceHeight
        morphToHeight = island.targetSurfaceHeight

        // Lock the completed corner radius before clearing closing states.
        morphFromRadius = island.targetSurfaceRadius
        morphToRadius = island.targetSurfaceRadius

        morphProgress = 1

        morphReturningToCompact = false

        if (
            island.calendarClosing
            && !island.calendarPopupOpen
        )
            island.calendarClosing = false

        if (
            island.weatherClosing
            && !island.weatherPopupOpen
        )
            island.weatherClosing = false

        if (
            island.powerClosing
            && !island.powerPopupOpen
        )
            island.powerClosing = false

        if (
            island.inputClosing
            && !island.inputPopupOpen
        )
            island.inputClosing = false

        if (
            island.controlCentreClosing
            && !island.controlCentrePopupOpen
        )
            island.controlCentreClosing = false

        if (
            island.dashboardClosing
            && !island.dashboardPopupOpen
        )
            island.dashboardClosing = false

        if (
            island.spotlightClosing
            && !island.spotlightPopupOpen
        )
            island.spotlightClosing = false

        if (island.contentMode === "transition") {
            island.contentMode =
                island.moduleOpen ? "module" : "idle"
        }

        if (
            !island.moduleOpen
            && island.contentMode === "idle"
        ) {
            // Fallback for reduced motion or skipped morph.
            island.systemTrayRevealPending = false
            island.systemTrayReady = true
        }

        surfaceMorphFinished()
    }

    // =================================
    // START MORPH
    // =================================

    function startSurfaceMorph() {

        const nextWidth =
            island.targetSurfaceWidth

        const nextHeight =
            island.targetSurfaceHeight

        const nextRadius =
            island.targetSurfaceRadius

        // Capture actual rendered geometry first.
        const currentWidth =
            surfaceItem.width

        const currentHeight =
            surfaceItem.height

        const currentRadius =
            surfaceItem.radius

        // Limit overshoot only when returning to compact.
        morphReturningToCompact =
            nextHeight < currentHeight
            && (
                (
                    island.moduleOpen
                    && nextHeight <= island.settings.moduleHeight + 0.5
                    && (
                      island.dashboardClosing
                        || island.spotlightClosing
                        || island.calendarClosing
                        || island.weatherClosing
                        || island.powerClosing
                        || island.inputClosing
                        || island.controlCentreClosing
                    )
                )
                ||
                (
                    !island.moduleOpen
                    && !island.idleHovered
                    && nextHeight <= island.settings.pillHeight + 0.5
                )
            )

        // Avoid restarting an identical active transition.
        if (
            morphAnimation.running
            && Math.abs(morphToWidth - nextWidth) < 0.1
            && Math.abs(morphToHeight - nextHeight) < 0.1
            && Math.abs(morphToRadius - nextRadius) < 0.1
        )
            return
        // Stop previous transition before retargeting.
        morphAnimation.stop()

        // Reduced motion.
        if (!island.settings.motion.global.motionEnabled) {
            morphFromWidth = nextWidth
            morphToWidth = nextWidth

            morphFromHeight = nextHeight
            morphToHeight = nextHeight

            morphProgress = 1

            finishSurfaceMorph()
            return
        }

        if (!island.settings.motion.global.motionEnabled) {

            morphFromWidth = nextWidth
            morphToWidth = nextWidth

            morphFromHeight = nextHeight
            morphToHeight = nextHeight

            morphFromRadius = nextRadius
            morphToRadius = nextRadius

            morphProgress = 1

            finishSurfaceMorph()
            return
        }

        // Skip animation if geometry already matches.
        if (
            Math.abs(currentWidth - nextWidth)
                <= island.settings.motion.morph.geometryEpsilon
            &&
            Math.abs(currentHeight - nextHeight)
                <= island.settings.motion.morph.geometryEpsilon
        ) {
            morphFromWidth = nextWidth
            morphToWidth = nextWidth

            morphFromHeight = nextHeight
            morphToHeight = nextHeight

            morphProgress = 1

            finishSurfaceMorph()
            return
        }

        if (
            Math.abs(currentWidth - nextWidth)
                <= island.settings.motion.morph.geometryEpsilon
            &&
            Math.abs(currentHeight - nextHeight)
                <= island.settings.motion.morph.geometryEpsilon
            &&
            Math.abs(currentRadius - nextRadius)
                <= island.settings.motion.morph.geometryEpsilon
        )

        morphFromRadius = nextRadius
        morphToRadius = nextRadius

        // Start from actual current geometry.
        morphFromWidth = currentWidth
        morphFromHeight = currentHeight
        morphFromRadius = currentRadius

        morphToWidth = nextWidth
        morphToHeight = nextHeight
        morphToRadius = nextRadius

        // Restart normalized progress.
        morphProgress = 0

        morphAnimation.from = 0
        morphAnimation.to = 1

        morphAnimation.start()
    }

    // =================================
    // ANIMATION
    // =================================

    IslandMorphAnimation {
        id: morphAnimation

        settings: root.island.settings
        compacting: root.morphReturningToCompact

        target: root
        property: "morphProgress"

        from: 0
        to: 1

        onFinished: root.finishSurfaceMorph()
    }
}