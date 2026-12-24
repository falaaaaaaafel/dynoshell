import QtQuick
import Quickshell.Io
import "../data/PrivacyIndicators.js" as PrivacyIndicators
import "../data/SystemLevels.js" as SystemLevels

// Is any app recording from a microphone? Shown as a red dot on the island.
//
// No polling: `pactl subscribe` (PipeWire's PulseAudio server) reports when a
// recording stream starts or stops, and then the recording streams are read
// once (`pactl list short source-outputs`, with the sources to leave out the
// speakers' monitors). If pactl is missing or keeps exiting, the watch stops
// after a few tries with a growing delay and the dot stays hidden; the reason
// is logged once.
QtObject {
    id: root

    // Watch while true (the shell turns it off when the dots are not shown).
    property bool watching: true

    property bool microphoneInUse: false

    // Tests shorten the restart delay.
    property real backoffScale: 1.0

    property bool live: false
    property int failures: 0
    readonly property int maxFailures: 4
    readonly property bool abandoned: failures >= maxFailures
    property double startedAt: 0

    property string sourcesText: ""

    function refresh() {
        if (!root.watching || sourcesQuery.running || recordersQuery.running)
            return

        sourcesQuery.running = true
    }

    function stopped() {
        if (!root.live)
            return

        root.live = false

        if (!root.watching)
            return

        if (Date.now() - root.startedAt > 60000)
            root.failures = 0
        else
            root.failures += 1

        if (root.abandoned) {
            console.warn("[Privacy] pactl subscribe keeps stopping; the microphone dot is turned off.")
            root.microphoneInUse = false
            return
        }

        restart.interval = Math.max(1, Math.round(SystemLevels.restartDelay(root.failures - 1) * root.backoffScale))
        restart.start()
    }

    readonly property var events: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: PrivacyIndicators.SUBSCRIBE_COMMAND
        running: root.watching && !root.abandoned && !restart.running

        stdout: SplitParser {
            onRead: data => {
                if (!PrivacyIndicators.isRecorderEvent(data))
                    return

                debounce.restart()
            }
        }

        onRunningChanged: {
            if (running) {
                root.live = true
                root.startedAt = Date.now()
                // Something may already be recording.
                root.refresh()
            } else {
                root.stopped()
            }
        }

        onExited: root.stopped()
    }

    readonly property var sourcesQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: PrivacyIndicators.SOURCES_COMMAND

        stdout: StdioCollector {
            id: sourcesOutput
        }

        // The recording streams are read even if the sources could not be:
        // an unknown source counts as a microphone.
        onExited: (exitCode, exitStatus) => {
            root.sourcesText = exitCode === 0 ? String(sourcesOutput.text || "") : ""

            if (root.watching)
                recordersQuery.running = true
        }
    }

    readonly property var recordersQuery: Command {
        // pactl translates its output; the parsers read the English text.
        environment: ({ LC_ALL: "C" })

        command: PrivacyIndicators.RECORDERS_COMMAND

        stdout: StdioCollector {
            id: recordersOutput
        }

        onExited: (exitCode, exitStatus) => {
            root.microphoneInUse = exitCode === 0
                && root.watching
                && PrivacyIndicators.microphoneInUse(root.sourcesText, String(recordersOutput.text || ""))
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

    onWatchingChanged: {
        if (!root.watching) {
            restart.stop()
            root.microphoneInUse = false
            return
        }

        root.failures = 0
    }
}
