import QtQuick
import Quickshell.Io
import "../data/SystemLevels.js" as SystemLevels

// Output volume (PipeWire, `wpctl`) and screen brightness (`brightnessctl`).
//
// While `monitoring` is true the values are re-read every two seconds so
// changes made elsewhere show up. Slider drags are coalesced: at most one set
// command runs at a time and only the newest requested value is applied after
// it finishes. Each feature is "available" only after its tool answered once.
QtObject {
    id: root

    property bool monitoring: false

    property int volume: 0
    property bool muted: false
    property bool volumeAvailable: false

    property int brightness: 0
    property bool brightnessAvailable: false

    // Newest value waiting for the running set command; -1 = none.
    property int pendingVolume: -1
    property int pendingBrightness: -1

    function refresh() {
        if (!volumeQuery.running && !volumeSet.running && root.pendingVolume < 0)
            volumeQuery.running = true

        if (!brightnessQuery.running && !brightnessSet.running && root.pendingBrightness < 0)
            brightnessQuery.running = true
    }

    // =================================
    // VOLUME
    // =================================

    function setVolume(percent) {
        if (!root.volumeAvailable)
            return false

        root.volume = Math.max(0, Math.min(100, Math.round(Number(percent) || 0)))
        root.pendingVolume = root.volume
        root.flushVolume()

        return true
    }

    function flushVolume() {
        if (volumeSet.running || root.pendingVolume < 0)
            return

        volumeSet.command = SystemLevels.volumeSetCommand(root.pendingVolume)
        root.pendingVolume = -1
        volumeSet.running = true
    }

    function toggleMute() {
        if (!root.volumeAvailable || muteToggle.running)
            return false

        root.muted = !root.muted
        muteToggle.running = true

        return true
    }

    // =================================
    // BRIGHTNESS
    // =================================

    function setBrightness(percent) {
        if (!root.brightnessAvailable)
            return false

        root.brightness = Math.max(
            SystemLevels.MINIMUM_BRIGHTNESS,
            Math.min(100, Math.round(Number(percent) || 0))
        )

        root.pendingBrightness = root.brightness
        root.flushBrightness()

        return true
    }

    function flushBrightness() {
        if (brightnessSet.running || root.pendingBrightness < 0)
            return

        brightnessSet.command = SystemLevels.brightnessSetCommand(root.pendingBrightness)
        root.pendingBrightness = -1
        brightnessSet.running = true
    }

    // =================================
    // PROCESSES
    // =================================

    readonly property var volumeQuery: Process {
        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = SystemLevels.parseVolume(this.text)

                root.volumeAvailable = parsed !== null

                // Do not fight a drag that is still being applied.
                if (parsed && root.pendingVolume < 0 && !volumeSet.running) {
                    root.volume = parsed.percent
                    root.muted = parsed.muted
                }
            }
        }
    }

    readonly property var volumeSet: Process {
        onExited: Qt.callLater(() => {
            root.flushVolume()
            root.refresh()
        })
    }

    readonly property var muteToggle: Process {
        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]

        onExited: Qt.callLater(root.refresh)
    }

    readonly property var brightnessQuery: Process {
        command: ["brightnessctl", "-m"]

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = SystemLevels.parseBrightness(this.text)

                root.brightnessAvailable = parsed !== null

                if (parsed !== null && root.pendingBrightness < 0 && !brightnessSet.running)
                    root.brightness = parsed
            }
        }
    }

    readonly property var brightnessSet: Process {
        onExited: Qt.callLater(() => {
            root.flushBrightness()
            root.refresh()
        })
    }

    readonly property var pollTimer: Timer {
        interval: 2000
        repeat: true
        running: root.monitoring

        onTriggered: root.refresh()
    }

    onMonitoringChanged: {
        if (root.monitoring)
            root.refresh()
    }

    Component.onCompleted: root.refresh()
}
