
import QtQuick
import "../data/IdleTransient.js" as IdleTransient

Item {
    id: root

    required property var settings
    required property var timeSource
    required property bool expanded

    required property real surfaceHeight

    // Rendered surface width and the transient state (level HUD / mini
    // media player). `liveState` may be null; then the idle content is unchanged.
    property real surfaceWidth: compactWidth
    property var liveState: null

    // The mini media player gives way to the clock and date while hovered.
    readonly property string transientMode:
        IdleTransient.visibleMode(liveState ? liveState.mode : "", hovered)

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

    // =================================
    // SINGLE SOURCE OF HOVER STATE
    // =================================

    readonly property bool hovered:
        idleHover.hovered

    // =================================
    // CONTENT GEOMETRY
    // =================================

    readonly property real compactWidth:
        content.compactContentWidth
        + settings.horizontalPadding * 2

    readonly property real expandedWidth:
        Math.max(
            settings.hoverMinWidth,
            Math.ceil(
                content.expandedContentWidth
                * settings.effectiveHoverContentScale
                + settings.hoverHorizontalPadding * 2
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

    Loader {
        id: mediaLoader

        active: root.transientMode === "media" || opacity > 0.01

        x: (root.width - width) / 2
        y: root.settings.hoverAreaPaddingY + (root.surfaceHeight - height) / 2

        width: Math.max(0, root.surfaceWidth - root.transientInset * 2)
        height: Math.max(0, root.surfaceHeight - 14)

        opacity: root.transientMode === "media" ? 1 : 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 160
                easing.type: Easing.OutCubic
            }
        }

        sourceComponent: IdleMediaMini {
            settings: root.settings

            title: root.liveState.mediaTitle
            artist: root.liveState.mediaArtist
            artUrl: root.liveState.mediaArtUrl
            playing: root.liveState.mediaPlaying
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
