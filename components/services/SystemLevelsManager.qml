import QtQuick
import Quickshell.Io
import "../data/SystemLevels.js" as SystemLevels

// Output volume (PipeWire, `wpctl`) and screen brightness (`brightnessctl` for
// the built-in panel, `ddcutil` / DDC-CI for external monitors).
//
// One brightness value drives every screen: the built-in panel and each
// external monitor that answers DDC/CI are set to the same percentage.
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

    // Built-in panel (brightnessctl) and external monitors (ddcutil).
    property bool internalBrightnessAvailable: false
    property var externalDisplays: []          // [{ bus, name, max }]

    readonly property bool brightnessAvailable:
        internalBrightnessAvailable || externalDisplays.length > 0

    property double lastDdcDetect: 0

    // Newest value waiting for the running set command; -1 = none.
    property int pendingVolume: -1
    property int pendingBrightness: -1

    function refresh() {
        if (!volumeQuery.running && !volumeSet.running && root.pendingVolume < 0)
            volumeQuery.running = true

        if (!brightnessQuery.running && !root.brightnessBusy && root.pendingBrightness < 0)
            brightnessQuery.running = true

        root.detectExternalDisplays(false)
    }

    // ddcutil is slow (seconds), so displays are probed once and then only
    // when the Control Centre is reopened after a minute or more.
    function detectExternalDisplays(force) {
        if (ddcDetect.running || ddcGet.running)
            return

        if (!force && root.lastDdcDetect !== 0)
            return

        root.lastDdcDetect = Date.now()
        ddcDetect.running = true
    }

    // Probes the detected displays one after another.
    property var ddcProbeQueue: []
    property var ddcProbeResults: []

    function probeNextDisplay() {
        if (root.ddcProbeQueue.length === 0) {
            root.externalDisplays = root.ddcProbeResults

            // Without a built-in panel, show the first external one.
            if (!root.internalBrightnessAvailable
                    && root.ddcProbeResults.length > 0
                    && root.pendingBrightness < 0
                    && !root.brightnessBusy) {
                root.brightness = root.ddcProbeResults[0].percent
            }

            return
        }

        const display = root.ddcProbeQueue[0]
        root.ddcProbeQueue = root.ddcProbeQueue.slice(1)

        ddcGet.display = display
        ddcGet.command = SystemLevels.ddcGetCommand(display.bus)
        ddcGet.running = true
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

    readonly property bool brightnessBusy:
        brightnessSet.running || ddcSet.running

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
        if (root.brightnessBusy || root.pendingBrightness < 0)
            return

        const value = root.pendingBrightness
        root.pendingBrightness = -1

        if (root.internalBrightnessAvailable) {
            brightnessSet.command = SystemLevels.brightnessSetCommand(value)
            brightnessSet.running = true
        }

        if (root.externalDisplays.length > 0) {
            ddcSet.command = SystemLevels.ddcSetCommand(root.externalDisplays, value)
            ddcSet.running = true
        }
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

                root.internalBrightnessAvailable = parsed !== null

                if (parsed !== null && root.pendingBrightness < 0 && !root.brightnessBusy)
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

    readonly property var ddcDetect: Process {
        command: SystemLevels.DDC_DETECT_COMMAND

        stdout: StdioCollector {
            onStreamFinished: {
                root.ddcProbeResults = []
                root.ddcProbeQueue = SystemLevels.parseDdcDisplays(this.text)
            }
        }

        // Continue only once the process is gone: a Process cannot be
        // restarted from inside its own stream callback.
        onExited: root.probeNextDisplay()
    }

    readonly property var ddcGet: Process {
        property var display: null

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = SystemLevels.parseDdcBrightness(this.text)

                if (parsed !== null && ddcGet.display) {
                    root.ddcProbeResults = root.ddcProbeResults.concat([{
                        bus: ddcGet.display.bus,
                        name: ddcGet.display.name,
                        max: parsed.max,
                        percent: parsed.percent
                    }])
                }
            }
        }

        onExited: root.probeNextDisplay()
    }

    // Writing to a monitor takes a while; later drags are coalesced.
    readonly property var ddcSet: Process {
        onExited: Qt.callLater(root.flushBrightness)
    }

    readonly property var pollTimer: Timer {
        interval: 2000
        repeat: true
        running: root.monitoring

        onTriggered: root.refresh()
    }

    onMonitoringChanged: {
        if (root.monitoring) {
            root.refresh()
            root.detectExternalDisplays(Date.now() - root.lastDdcDetect > 60000)
        }
    }

    Component.onCompleted: root.refresh()
}
