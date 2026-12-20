import QtQuick
import Quickshell.Io
import "../data/AudioDevices.js" as AudioDevices
import "../data/SystemLevels.js" as SystemLevels

// Sound devices for Settings > Sound & Display: which speakers or headphones
// play and which microphone records, the microphone's level and mute, and the
// volume of every app that plays sound.
//
// It runs only while `monitoring` is true (the Sound & Display page is open).
// No polling: `pactl subscribe` reports changes, and then everything is read
// once (`pactl --format=json info`, `list sinks`, `list sources`, `list
// sink-inputs`). That needs PulseAudio 16+ or PipeWire's pipewire-pulse; with
// an older pactl, or none, `available` stays false and the page says why.
// If pactl subscribe keeps exiting, the watch stops after a few tries with a
// growing delay; what was read last stays shown.
//
// Changes run one command at a time; while one runs, only the newest value
// for each control waits (a slider drag sends dozens).
QtObject {
    id: root

    property bool monitoring: false

    // Tests shorten the restart delay.
    property real backoffScale: 1.0

    // Read at least once with the JSON format.
    property bool available: false
    property bool loaded: false
    property string problem: ""

    property string defaultSink: ""
    property string defaultSource: ""

    // [{ index, name, label, volume, muted, isDefault, icon }]
    property var outputs: []
    property var inputs: []

    // [{ index, label, detail, volume, muted, paused, iconName }]
    property var streams: []

    readonly property var currentInput: AudioDevices.chosen(root.inputs)
    readonly property var currentOutput: AudioDevices.chosen(root.outputs)

    readonly property int maximumPercent: AudioDevices.MAXIMUM_PERCENT

    // `pactl subscribe` state.
    property bool live: false
    property int failures: 0
    readonly property int maxFailures: 4
    readonly property bool abandoned: failures >= maxFailures
    property double startedAt: 0

    // What the running read has collected so far.
    property string infoText: ""
    property string sinksText: ""
    property string sourcesText: ""
    property bool readAgain: false

    // Waiting changes: key -> command; `pendingOrder` keeps their order.
    property var pendingCommands: ({})
    property var pendingOrder: []

    // =================================
    // ACTIONS
    // =================================

    function refresh() {
        if (!root.monitoring)
            return

        if (infoQuery.running || sinksQuery.running || sourcesQuery.running || streamsQuery.running) {
            root.readAgain = true
            return
        }

        root.readAgain = false
        infoQuery.running = true
    }

    function setDefaultOutput(name) {
        return root.queue("default-sink", AudioDevices.setDefaultCommand("sink", name))
    }

    function setDefaultInput(name) {
        return root.queue("default-source", AudioDevices.setDefaultCommand("source", name))
    }

    function setInputVolume(percent) {
        const input = root.currentInput
        return input !== null
            && root.queue("source-volume", AudioDevices.setDeviceVolumeCommand("source", input.name, percent))
    }

    function setInputMuted(muted) {
        const input = root.currentInput
        return input !== null
            && root.queue("source-mute", AudioDevices.setDeviceMuteCommand("source", input.name, muted))
    }

    function setStreamVolume(index, percent) {
        return root.queue("stream-volume-" + index, AudioDevices.setStreamVolumeCommand(index, percent))
    }

    function setStreamMuted(index, muted) {
        return root.queue("stream-mute-" + index, AudioDevices.setStreamMuteCommand(index, muted))
    }

    function queue(key, command) {
        if (!command || command.length === 0)
            return false

        const next = Object.assign({}, root.pendingCommands)

        if (next[key] === undefined)
            root.pendingOrder = root.pendingOrder.concat([key])

        next[key] = command
        root.pendingCommands = next

        root.runNext()
        return true
    }

    function runNext() {
        if (setter.running || root.pendingOrder.length === 0)
            return

        const key = root.pendingOrder[0]
        const next = Object.assign({}, root.pendingCommands)
        const command = next[key]

        delete next[key]
        root.pendingCommands = next
        root.pendingOrder = root.pendingOrder.slice(1)

        setter.command = command
        setter.running = true
    }

    function stopped() {
        if (!root.live)
            return

        root.live = false

        if (!root.monitoring)
            return

        if (Date.now() - root.startedAt > 60000)
            root.failures = 0
        else
            root.failures += 1

        if (root.abandoned) {
            console.warn("[Audio] pactl subscribe keeps stopping; the device lists are no longer updated.")
            return
        }

        restart.interval = Math.max(1, Math.round(SystemLevels.restartDelay(root.failures - 1) * root.backoffScale))
        restart.start()
    }

    function readFailed(exitCode, errorText) {
        const detail = String(errorText || "").trim()

        root.available = false
        root.loaded = true
        root.problem = exitCode === 127 || detail.indexOf("not found") >= 0
            ? "pactl is not installed (it comes with pipewire-pulse or pulseaudio)."
            : detail.indexOf("format") >= 0 || detail.indexOf("Invalid") >= 0 || detail.indexOf("unrecognized") >= 0
              ? "This pactl is too old to list devices (PulseAudio 16 or newer is needed)."
              : "The sound server could not be read" + (detail !== "" ? ": " + detail.split("\n")[0] : ".")
    }

    // =================================
    // PROCESSES
    // =================================

    readonly property var events: Process {
        command: AudioDevices.SUBSCRIBE_COMMAND
        running: root.monitoring && !root.abandoned && !restart.running

        stdout: SplitParser {
            onRead: data => {
                if (!AudioDevices.isDeviceEvent(data))
                    return

                debounce.restart()
            }
        }

        onRunningChanged: {
            if (running) {
                root.live = true
                root.startedAt = Date.now()
            } else {
                root.stopped()
            }
        }

        onExited: root.stopped()
    }

    readonly property var infoQuery: Process {
        command: ["pactl", "--format=json", "info"]

        stdout: StdioCollector { id: infoOutput }
        stderr: StdioCollector { id: infoErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, infoErrors.text)
                return
            }

            root.infoText = String(infoOutput.text || "")
            sinksQuery.running = true
        }
    }

    readonly property var sinksQuery: Process {
        command: ["pactl", "--format=json", "list", "sinks"]

        stdout: StdioCollector { id: sinksOutput }
        stderr: StdioCollector { id: sinksErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, sinksErrors.text)
                return
            }

            root.sinksText = String(sinksOutput.text || "")
            sourcesQuery.running = true
        }
    }

    readonly property var sourcesQuery: Process {
        command: ["pactl", "--format=json", "list", "sources"]

        stdout: StdioCollector { id: sourcesOutput }
        stderr: StdioCollector { id: sourcesErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, sourcesErrors.text)
                return
            }

            root.sourcesText = String(sourcesOutput.text || "")
            streamsQuery.running = true
        }
    }

    readonly property var streamsQuery: Process {
        command: ["pactl", "--format=json", "list", "sink-inputs"]

        stdout: StdioCollector { id: streamsOutput }
        stderr: StdioCollector { id: streamsErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.readFailed(exitCode, streamsErrors.text)
                return
            }

            const info = AudioDevices.parseInfo(root.infoText)

            root.defaultSink = info.defaultSink
            root.defaultSource = info.defaultSource
            root.outputs = AudioDevices.parseDevices(root.sinksText, info.defaultSink, "sink")
            root.inputs = AudioDevices.parseDevices(root.sourcesText, info.defaultSource, "source")
            root.streams = AudioDevices.parseStreams(String(streamsOutput.text || ""))

            root.available = true
            root.loaded = true
            root.problem = ""

            if (root.readAgain)
                Qt.callLater(root.refresh)
        }
    }

    readonly property var setter: Process {
        stderr: StdioCollector { id: setterErrors }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                console.warn("[Audio] A change was refused:", (setter.command || []).join(" "), String(setterErrors.text || "").trim())

            Qt.callLater(root.runNext)

            // Without a live event stream, read the result once.
            if (!root.live)
                debounce.restart()
        }
    }

    // One read follows a burst of events.
    readonly property var debounce: Timer {
        interval: 150
        repeat: false

        onTriggered: root.refresh()
    }

    readonly property var restart: Timer {
        repeat: false
    }

    onMonitoringChanged: {
        if (!root.monitoring) {
            restart.stop()
            debounce.stop()
            return
        }

        // A new look at the page gives pactl a fresh chance.
        root.failures = 0
        root.refresh()
    }

    Component.onCompleted: root.refresh()
}
