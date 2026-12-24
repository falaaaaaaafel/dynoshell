import QtQuick
import "../animations"
import "../theme"

// The media waveform as its own small pill, right of the resting island
// (the notification pill goes right of it). Shown while a player is
// present; the bars move only while it plays. A click opens the Control
// Centre with the media controls. It fades out while the pill module is
// open, which shows the player itself.
Item {
    id: root

    required property var settings
    required property bool moduleOpen
    required property bool systemTrayReady

    property bool mediaVisible: false
    property bool mediaPlaying: false

    signal activated()

    readonly property bool shownNow: root.mediaVisible && root.systemTrayReady && !root.moduleOpen
    readonly property bool pointerHovered: hover.hovered
    readonly property alias waveform: waveform

    // R59: the waveform's end air equals its air above and below its
    // tallest bars, so the block sits concentric in the capsule.
    readonly property real horizontalPadding: Math.max(0, (root.height - waveform.maxHeight) / 2)

    width: waveform.implicitWidth + root.horizontalPadding * 2
    height: root.settings.systemTrayHeight

    opacity: root.shownNow ? 1 : 0

    // Kept while its fade-out runs.
    visible: root.shownNow || opacity > 0.001

    enabled: root.shownNow

    z: 4

    GlobalShadow {
        anchors.fill: surface
        z: -1

        shadowSettings: root.settings.shadowSettings
        cornerRadius: surface.roundRadius
    }

    SmoothRectangle {
        id: surface

        anchors.fill: parent

        radius: root.settings.capsuleRadius(width, height)
        smoothness: root.settings.cornerSmoothness
        color: root.settings.idleColors.surfaceColor

        border.width: root.settings.surfaceOutlineEnabled ? root.settings.surfaceOutlineWidth : 0
        border.color: root.settings.idleColors.outlineColor
    }

    Waveform {
        id: waveform

        settings: root.settings

        // Exact centre (anchors would snap it to whole pixels).
        x: (root.width - width) / 2
        y: (root.height - height) / 2

        barCount: root.settings.mediaWaveBars
        barWidth: root.settings.mediaWaveBarWidth
        barSpacing: root.settings.mediaWaveBarSpacing
        maxHeight: Math.round(root.height * 0.5)
        restHeight: 2.5

        // The bars stop (and cost nothing) while the pill is hidden.
        playing: root.mediaPlaying && root.shownNow

        color: hover.hovered || tap.pressed
            ? root.settings.pillColors.activeColor
            : root.settings.mediaTinted(root.settings.idleColors.clockColor, 1.0)
    }

    HoverHandler {
        id: hover

        enabled: root.enabled
        blocking: false
        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: tap

        enabled: root.enabled
        gesturePolicy: TapHandler.ReleaseWithinBounds

        onTapped: root.activated()
    }

    Behavior on opacity {
        enabled: root.settings.motion.global.motionEnabled

        IslandTransitionAnimation {
            settings: root.settings
            channel: "pill"
            durationOverride: root.settings.systemTrayFadeDuration
        }
    }
}
