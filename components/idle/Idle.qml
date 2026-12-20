
import QtQuick

Item {
    id: root

    required property var settings
    required property var timeSource
    required property bool expanded

    required property real surfaceHeight

    // Rendered surface width and the live state (level HUD, mini media
    // player). `liveState` may be null; then the idle content is unchanged.
    property real surfaceWidth: compactWidth
    property var liveState: null

    // Charging state shown next to the clock: "charging", "plugged" or "".
    property string chargeMode: ""

    // Privacy dots (microphone in use, screen recording).
    property bool microphoneInUse: false
    property bool screenRecording: false

    // "hud" replaces the idle content; the media player decorates it.
    readonly property string transientMode:
        liveState ? liveState.mode : ""

    readonly property bool mediaVisible:
        liveState ? liveState.mediaVisible : false

    readonly property real transientInset: 20

    readonly property real surfaceProgress: {
        const compactHeight =
            root.settings.pillHeight

        const expandedHeight =
            root.settings.expandedHeight

        const range =
            expandedHeight - compactHeight

        if (range <= 0.001)
            return 0.0

        return Math.max(
            0.0,
            Math.min(
                1.0,
                (
                    root.surfaceHeight
                    - compactHeight
                ) / range
            )
        )
    }

    property bool tapBlocked: false

    signal dashboardRequested()

    readonly property bool logoHovered:
        content.logoHovered

    signal activated()

    // Independent hover-region boundaries.
    property real hoverLeftInset: 0
    property real hoverRightInset: 0

    property alias hoverInputRegion: idleHoverRegion
    readonly property alias contentItem: content

    // =================================
    // SINGLE SOURCE OF HOVER STATE
    // =================================

    readonly property bool hovered:
        idleHover.hovered

    // =================================
    // CONTENT GEOMETRY
    // =================================

    // With media the cover and waveform carry their own edge padding (and
    // scale with the content), so the surface adds none.
    readonly property real compactWidth:
        content.compactContentWidth
        + (mediaVisible ? 0 : settings.horizontalPadding * 2)

    readonly property real expandedWidth:
        Math.max(
            settings.hoverMinWidth,
            Math.ceil(
                content.expandedContentWidth
                * settings.effectiveHoverContentScale
                + (mediaVisible ? 0 : settings.hoverHorizontalPadding * 2)
            )
        )

    implicitWidth: compactWidth

    implicitHeight:
        settings.expandedHeight
        + settings.hoverAreaPaddingY * 2

    // =================================
    // IDLE CONTENT
    // =================================

    IdleContent {
        id: content

        settings: root.settings

        mediaVisible: root.mediaVisible
        mediaPlaying: root.liveState ? root.liveState.mediaPlaying : false
        mediaArtUrl: root.liveState ? root.liveState.mediaArtUrl : ""
        chargeMode: root.chargeMode
        microphoneInUse: root.microphoneInUse
        screenRecording: root.screenRecording

        onLogoActivated: root.dashboardRequested()

        timeSource: root.timeSource
        surfaceProgress: root.surfaceProgress

        opacity: root.transientMode === "" ? 1 : 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 140
                easing.type: Easing.OutCubic
            }
        }

        width: implicitWidth
        height: implicitHeight

        x: (root.width - width) / 2

        // Align content to the active surface height.
        // Center content against the currently rendered surface.
        y:
            root.settings.hoverAreaPaddingY
            + (root.surfaceHeight - height) / 2
    }

    // =================================
    // TRANSIENT STATES
    // =================================

    Loader {
        id: hudLoader

        active: root.transientMode === "hud" || opacity > 0.01

        x: (root.width - width) / 2
        y: root.settings.hoverAreaPaddingY + (root.surfaceHeight - height) / 2

        width: Math.max(0, root.surfaceWidth - root.transientInset * 2)
        height: root.settings.pillHeight

        opacity: root.transientMode === "hud" ? 1 : 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        sourceComponent: IdleHud {
            settings: root.settings
            hud: root.liveState.hud
        }
    }

    // =================================
    // DYNAMIC HOVER REGION
    // =================================

    Item {
        id: idleHoverRegion

        x: root.hoverLeftInset
        y: 0

        width: Math.max(
            0,
            root.width
            - root.hoverLeftInset
            - root.hoverRightInset
        )

        height: root.height

        HoverHandler {
            id: idleHover

            enabled: root.enabled

            blocking: false
        }
    }

    // =================================
    // CLICK INTERACTION
    // =================================

    TapHandler {
        enabled:
            root.enabled
            && !root.tapBlocked
            && !root.logoHovered

        acceptedButtons: Qt.LeftButton

        onTapped:
            root.activated()
    }
}
