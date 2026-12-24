import QtQuick
import Quickshell.Io
import "../data/SystemLevels.js" as SystemLevels

// Output volume (PipeWire, `wpctl`) and screen brightness (`brightnessctl` for
// the built-in panel, `ddcutil` / DDC-CI for external monitors).
//
// One brightness value drives every screen: the built-in panel and each
// external monitor that answers DDC/CI are set to the same percentage.
//
// While `monitoring` is true, changes made elsewhere are noticed without
// polling the volume: `pactl subscribe` reports sink events and the volume is
// re-read once per burst of events. If pactl is missing or keeps failing, the
// volume falls back to the slow timer. The panel brightness is re-read when
// the kernel reports a backlight change (`udevadm monitor`, R53); only when
// that is not available is it re-read on the slow timer (only while
// monitoring and only if a backlight answered). Slider drags are coalesced: at
// most one set command runs at a time and only the newest requested value is
// applied after it finishes. Each feature is "available" only after its tool
// answered. A backlight that never answered is not polled again; a volume
// that cannot be read (PipeWire not running yet, no output device) is tried
// again on the slow timer while monitoring, and the reason is logged once.
QtObject {
    id: root

    property bool monitoring: false

    property int volume: 0
    property bool muted: false
    property bool volumeAvailable: false

    // Output device generation (R57): goes up for each reading that belongs
    // to a device switch or to the volume coming online, so the HUD treats
    // that reading as a new baseline instead of a change.
    property int volumeOutput: 0
    // True while the volume just read belongs to an output switch (the new device's own volume), not to a change
    // the user made: the shell plays no volume tick for it (R67).
    property bool volumeFromSwitch: false
    property double outputSwitchedAt: 0

    // Why the volume cannot be read ("" while it can). Logged when it changes.
    property string volumeProblem: ""

    property int brightness: 0

    // Built-in panel (brightnessctl) and external monitors (ddcutil).
    property bool internalBrightnessAvailable: false
    property var externalDisplays: []          // [{ bus, name, max }]

    readonly property bool brightnessAvailable: internalBrightnessAvailable || externalDisplays.length > 0

    property double lastDdcDetect: 0

    // Slow poll for what has no event source (milliseconds; tests lower it).
    property int pollInterval: 4000
    property real backoffScale: 1.0         // tests shorten the restart delay

    // `pactl subscribe` state. After `maxPactlFailures` quick exits in a row
    // the event source is abandoned and volume joins the slow poll.
    property bool pactlLive: false
    property int pactlFailures: 0
    readonly property int maxPactlFailures: 4
    readonly property bool pactlAbandoned: pactlFailures >= maxPactlFailures
    property double pactlStartedAt: 0

    // Newest value waiting for the running set command; -1 = none.
    property int pendingVolume: -1
    property int pendingBrightness: -1

    function refreshVolume() {
        if (!volumeQuery.running && !volumeSet.running && root.pendingVolume < 0)
            volumeQuery.running = true
    }

    function refreshBrightness() {
        if (!brightnessQuery.running && !root.brightnessBusy && root.pendingBrightness < 0)
            brightnessQuery.running = true
    }

    function refresh() {
        root.refreshVolume()
        root.refreshBrightness()
        root.detectExternalDisplays(false)
    }

    // The event source ended. A restart is only possible once the process is
    // gone, and only after a growing delay, so a broken pactl cannot spin.
    function pactlStopped() {
        if (!root.pactlLive)
            return

        root.pactlLive = false

        if (!root.monitoring)
            return

        if (Date.now() - root.pactlStartedAt > 60000)
            root.pactlFailures = 0
        else
            root.pactlFailures += 1

        if (!root.pactlAbandoned) {
            pactlRestart.interval = Math.max(
                1, Math.round(SystemLevels.restartDelay(root.pactlFailures - 1) * root.backoffScale))
            pactlRestart.start()
        }
    }

    // What the slow timer re-reads: brightness if a backlight answered and no
    // backlight events arrive, and volume only while no event source is
    // delivering changes.
    function pollTick() {
        if (root.internalBrightnessAvailable && !root.backlightLive)
            root.refreshBrightness()

        if (!root.volumeAvailable || !root.pactlLive)
            root.refreshVolume()
    }

    function reportVolumeProblem(problem) {
        if (problem === root.volumeProblem)
            return

        if (problem !== "")
            console.warn("[Levels] The volume cannot be read (wpctl get-volume @DEFAULT_AUDIO_SINK@):", problem)
        else
            console.log("[Levels] The volume can be read again.")

        root.volumeProblem = problem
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

    readonly property bool brightnessBusy: brightnessSet.running || ddcSet.running

    function setBrightness(percent) {
        if (!root.brightnessAvailable)
            return false

        root.brightness = Math.max(SystemLevels.MINIMUM_BRIGHTNESS, Math.min(100, Math.round(Number(percent) || 0)))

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

    readonly property var volumeQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"]

        stderr: StdioCollector {
            id: volumeQueryError
        }

        onExited: (exitCode, exitStatus) => {
            const parsed = SystemLevels.parseVolume(volumeQueryOutput.text)

            root.reportVolumeProblem(parsed !== null ? ""
                : SystemLevels.volumeProblem(exitCode, volumeQueryError.text, volumeQueryOutput.text))
        }

        stdout: StdioCollector {
            id: volumeQueryOutput

            onStreamFinished: {
                const parsed = SystemLevels.parseVolume(this.text)
                const now = Date.now()

                if (parsed && !root.volumeAvailable)
                    root.outputSwitchedAt = now

                // Do not fight a drag that is still being applied.
                if (parsed && root.pendingVolume < 0 && !volumeSet.running) {
                    root.volumeFromSwitch = SystemLevels.withinSettle(now, root.outputSwitchedAt)
                    if (root.volumeFromSwitch)
                        root.volumeOutput += 1

                    root.volume = parsed.percent
                    root.muted = parsed.muted
                }

                root.volumeAvailable = parsed !== null
            }
        }
    }

    readonly property var volumeSet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        onExited: Qt.callLater(() => {
            root.flushVolume()
            root.refresh()
        })
    }

    readonly property var muteToggle: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: ["wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", "toggle"]

        onExited: Qt.callLater(root.refresh)
    }

    readonly property var brightnessQuery: Process {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: SystemLevels.BRIGHTNESS_QUERY_COMMAND

        stdout: StdioCollector {
            onStreamFinished: {
                const parsed = SystemLevels.parseBrightness(this.text)

                root.internalBrightnessAvailable = parsed !== null

                if (parsed !== null && root.pendingBrightness < 0 && !root.brightnessBusy)
                    root.brightness = parsed
            }
        }
    }

    readonly property var brightnessSet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        onExited: Qt.callLater(() => {
            root.flushBrightness()
            root.refresh()
        })
    }

    readonly property var ddcDetect: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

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

    readonly property var ddcGet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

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
    readonly property var ddcSet: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        onExited: Qt.callLater(root.flushBrightness)
    }

    // Volume events. One read follows a burst of events (a slider drag in
    // another app emits dozens).
    readonly property var volumeEvents: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: SystemLevels.PACTL_SUBSCRIBE_COMMAND
        running: root.monitoring && root.volumeAvailable && !root.pactlAbandoned && !pactlRestart.running

        stdout: SplitParser {
            onRead: data => {
                if (!SystemLevels.isVolumeEvent(data))
                    return

                if (SystemLevels.isOutputSwitchEvent(data))
                    root.outputSwitchedAt = Date.now()

                root.pactlFailures = 0
                volumeEventDebounce.restart()
            }
        }

        onRunningChanged: {
            if (running) {
                root.pactlLive = true
                root.pactlStartedAt = Date.now()
            } else {
                root.pactlStopped()
            }
        }

        // `exited` and the running flag can both report the end; the first
        // one wins (pactlLive guards the second).
        onExited: root.pactlStopped()
    }

    readonly property var volumeEventDebounce: Timer {
        interval: 120
        repeat: false

        onTriggered: root.refreshVolume()
    }

    readonly property var pactlRestart: Timer {
        repeat: false
    }

    // Backlight events: one read per burst of changes (a held brightness key
    // sends many). If udevadm is missing or stops, the slow timer reads the
    // brightness instead until monitoring starts again.
    property bool backlightLive: false
    property bool backlightAbandoned: false

    function backlightStopped() {
        root.backlightLive = false

        if (root.monitoring)
            root.backlightAbandoned = true
    }

    readonly property var backlightEvents: Command {
        // The event lines are read as English text (as for every tool here).
        environment: ({ LC_ALL: "C" })

        command: SystemLevels.BACKLIGHT_EVENTS_COMMAND
        running: root.monitoring && root.internalBrightnessAvailable && !root.backlightAbandoned

        stdout: SplitParser {
            onRead: data => {
                if (SystemLevels.isBacklightEvent(data))
                    backlightEventDebounce.restart()
            }
        }

        onRunningChanged: {
            if (running)
                root.backlightLive = true
            else if (root.backlightLive)
                root.backlightStopped()
        }

        onExited: {
            if (root.backlightLive)
                root.backlightStopped()
        }
    }

    readonly property var backlightEventDebounce: Timer {
        interval: 120
        repeat: false

        onTriggered: root.refreshBrightness()
    }

    readonly property var pollTimer: Timer {
        interval: root.pollInterval
        repeat: true
        running: root.monitoring
            && ((root.internalBrightnessAvailable && !root.backlightLive) || !root.volumeAvailable || !root.pactlLive)

        onTriggered: root.pollTick()
    }

    // The brightness and the volume are on the screen (the Control Centre or a
    // page of Settings), and how many screens there are. The levels can be
    // watched all the time for the Island, so that alone is no moment to look
    // for new monitors (R75).
    property bool shown: false
    property int screenCount: 0

    onShownChanged: {
        if (!root.shown)
            return
        if (root.pactlAbandoned)
            root.pactlFailures = 0
        root.detectExternalDisplays(Date.now() - root.lastDdcDetect > 60000)
    }

    // A monitor needs a moment before it answers.
    onScreenCountChanged: {
        if (root.lastDdcDetect !== 0)
            screensSettle.restart()
    }

    readonly property var screensSettle: Timer {
        interval: 3000 * root.backoffScale

        onTriggered: {
            if (ddcDetect.running || ddcGet.running)
                screensSettle.restart()
            else
                root.detectExternalDisplays(true)
        }
    }

    onMonitoringChanged: {
        if (!root.monitoring) {
            pactlRestart.stop()
            return
        }

        // A new monitoring session gives pactl and udevadm a fresh chance.
        root.pactlFailures = 0
        root.backlightAbandoned = false
        root.refresh()
        root.detectExternalDisplays(Date.now() - root.lastDdcDetect > 60000)
    }

    Component.onCompleted: root.refresh()
}
