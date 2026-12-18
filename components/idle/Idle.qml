
import QtQuick
import "../animations"

Item {
    id: root

    required property var settings
    required property var timeSource
    required property bool expanded

    required property real surfaceHeight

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

    readonly property real activeScale:
        expanded
        ? settings.effectiveHoverContentScale
        : 1.0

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
