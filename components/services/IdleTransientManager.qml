import QtQuick
import Quickshell.Io
import "../data/IdleTransient.js" as IdleTransient

// Short-lived idle states: the level HUD (volume / brightness changed) and the
// mini media display (new track or playback started). The idle surface reads
// `mode` ("hud", "media" or "") and the matching data; nothing else here
// touches the layout.
QtObject {
    id: root

    required property var settings

    // ControlCentreManager: levels, media and refreshLevels().
    required property var source

    // True while the island is closed (idle). Popups never get a HUD.
    property bool idleActive: true

    readonly property bool hudEnabled: settings.idleHudEnabled
    readonly property bool mediaEnabled: settings.idleMediaMiniEnabled

    // =================================
    // PUBLIC STATE
    // =================================

    property bool hudActive: false
    property bool mediaActive: false

    readonly property string mode:
        root.idleActive
        ? IdleTransient.pickMode(
            root.hudActive && root.hudEnabled,
            root.mediaActive && root.mediaEnabled
        )
        : ""

    property var hud: ({ kind: "volume", percent: 0, icon: "volume", label: "" })

    readonly property string mediaTitle: String(source.mediaTrackTitle || "")
    readonly property string mediaArtist: String(source.mediaTrackArtist || "")
    readonly property url mediaArtUrl: source.mediaTrackArtUrl
    readonly property bool mediaPlaying: source.mediaIsPlaying

    // =================================
    // LEVEL CHANGES
    // =================================

    // Nothing is shown during the first seconds: readings settle then.
    property bool armed: false

    readonly property var levelReading: ({
        volume: source.volumeLevel,
        muted: source.volumeMuted,
        brightness: source.brightnessLevel,
        volumeAvailable: source.volumeAvailable,
        brightnessAvailable: source.brightnessAvailable
    })

    property var lastLevels: null

    onLevelReadingChanged: {
        const kind = root.armed
            ? IdleTransient.levelChange(root.lastLevels, root.levelReading)
            : ""

        root.lastLevels = root.levelReading

        if (kind === "")
            return

        root.hud = IdleTransient.describeLevel(kind, root.levelReading)
        root.hudActive = true
        hudTimer.restart()
    }

    // =================================
    // MEDIA CHANGES
    // =================================

    readonly property var mediaReading: ({
        key: IdleTransient.mediaKey(root.mediaTitle, root.mediaArtist),
        playing: root.mediaPlaying
    })

    property var lastMedia: null

    onMediaReadingChanged: {
        const started = root.armed
            && IdleTransient.mediaStarted(
                root.lastMedia,
                root.mediaReading.key,
                root.mediaReading.playing
            )

        root.lastMedia = root.mediaReading

        if (!started)
            return

        root.mediaActive = true
        mediaTimer.interval = Math.max(2, root.settings.idleMediaMiniSeconds) * 1000
        mediaTimer.restart()
    }

    // =================================
    // TIMERS
    // =================================

    property var hudTimer: Timer {
        id: hudTimer
        interval: 1600
        onTriggered: root.hudActive = false
    }

    property var mediaTimer: Timer {
        id: mediaTimer
        interval: 5000
        onTriggered: root.mediaActive = false
    }

    property var armTimer: Timer {
        interval: 3000
        running: true

        onTriggered: {
            root.lastLevels = root.levelReading
            root.lastMedia = root.mediaReading
            root.armed = true
        }
    }

    // =================================
    // FAST VOLUME DETECTION
    // =================================

    // `pactl subscribe` reports sink changes as they happen, so the HUD does
    // not wait for the two-second level poll. Brightness has no event source
    // and relies on the poll.
    property var volumeEvents: Process {
        command: ["pactl", "subscribe"]

        running: root.hudEnabled

        stdout: SplitParser {
            onRead: data => {
                const line = String(data)

                if (line.includes("on sink") || line.includes("on server"))
                    refreshDebounce.restart()
            }
        }

        // pactl missing or the audio server restarted: retry quietly.
        onExited: {
            if (root.hudEnabled)
                restartTimer.restart()
        }
    }

    property var refreshDebounce: Timer {
        id: refreshDebounce
        interval: 80
        onTriggered: root.source.refreshLevels()
    }

    property var restartTimer: Timer {
        id: restartTimer
        interval: 10000
        onTriggered: {
            if (root.hudEnabled)
                root.volumeEvents.running = true
        }
    }
}
