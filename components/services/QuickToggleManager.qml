
import QtQuick
import Quickshell.Io
import "../data/DndSchedule.js" as DndSchedule

QtObject {
    id: root

    required property var settings

    // =================================
    // PUBLIC STATES
    // =================================

    property bool dndEnabled: false
    readonly property bool dndBusy: dndQueryProcess.running || dndToggleProcess.running

    property bool caffeineStopRequested: false
    
    property bool recordingStopRequested: false
    property bool recordingSourceStopRequested: false

    property int recordingCountdown: 0

    property var recordingProcess: Process {
        id: recordingProcessObject

        stderr: StdioCollector {
            id: recordingError
        }

        onExited: (exitCode, exitStatus) => {

            if (
                !root.recordingStopRequested
                && exitCode !== 0
            ) {
                root.reportError(
                    "Screen Recording",
                    String(recordingError.text)
                )
            }

            root.recordingStopRequested = false
        }
    }


    property var recordingSourceProcess: Process {
        id: recordingSourceProcessObject

        stdout: StdioCollector {
            id: recordingSourceOutput
        }

        stderr: StdioCollector {
            id: recordingSourceError
        }

        onExited: (exitCode, exitStatus) => {
            if (root.recordingSourceStopRequested) {
                root.recordingSourceStopRequested = false
                return
            }

            const source =
                String(recordingSourceOutput.text || "").trim()

            if (exitCode !== 0 || source.length === 0) {
                root.reportError(
                    "Microphone",
                    String(recordingSourceError.text || "")
                        || "Unable to find the default microphone."
                )
                return
            }

            // Never pick an audio output monitor when the
            // user asked for a microphone input.
            if (source.endsWith(".monitor")) {
                root.reportError(
                    "Microphone",
                    "The default audio source is a monitor. Select a microphone input first."
                )
                return
            }

            root.startRecordingProcess(source)
        }
    }

    property var recordingCountdownTimer: Timer {
        interval: 1000
        repeat: true

        onTriggered: {
            if (root.recordingCountdown > 1) {
                root.recordingCountdown--
                return
            }

            root.recordingCountdownTimer.stop()
            root.recordingCountdown = 0

            root.beginRecording()
        }
    }
    
    readonly property bool recordingPending: recordingCountdown > 0 || recordingSourceProcess.running

    readonly property bool recordingBusy:
        recordingPending
        || recordingProcess.running

    readonly property bool caffeineEnabled:
        caffeineProcess.running

    readonly property bool screenshotBusy:
        screenshotProcess.running

    readonly property bool recordingActive: recordingProcess.running

    readonly property bool recordingMicEnabled: settings.controlCentreRecordingMicEnabled

    property string lastError: ""

    signal actionFailed(
        string action,
        string message
    )

    // =================================
    // ERROR HANDLING
    // =================================

    function reportError(action, message) {
        root.lastError = message

        console.warn(
            "[QuickToggle]",
            action,
            message
        )

        root.actionFailed(action, message)
    }

    // =================================
    // DND
    // =================================

    function updateDndState(output) {
        const activeModes = String(output)
            .trim()
            .split(/[\s,]+/)

        root.dndEnabled =
            activeModes.indexOf(
                root.settings.controlCentreDndMode
            ) >= 0

        root.dndStateChecked = true
    }

    // =================================
    // DND SCHEDULE
    // =================================

    // The schedule only undoes what it did itself: DND that the user turned
    // on by hand is never switched off when the window ends.
    property bool dndStateChecked: false
    property bool scheduleWindowWasActive: false
    property bool scheduleTurnedDndOn: false

    function evaluateDndSchedule() {
        if (!root.settings.dndScheduleEnabled) {
            root.scheduleWindowWasActive = false
            root.scheduleTurnedDndOn = false
            return
        }

        // Read the real state first; decide on the next tick.
        if (!root.dndStateChecked || root.dndBusy) {
            root.refreshDndState()
            return
        }

        const active = DndSchedule.isActive(
            DndSchedule.minutesOfDay(new Date()),
            DndSchedule.parseTime(root.settings.dndScheduleStart),
            DndSchedule.parseTime(root.settings.dndScheduleEnd)
        )

        if (active === root.scheduleWindowWasActive)
            return

        if (active) {
            if (!root.dndEnabled) {
                root.scheduleTurnedDndOn = true
                root.toggleDnd()
            }
        } else if (root.scheduleTurnedDndOn) {
            if (root.dndEnabled)
                root.toggleDnd()

            root.scheduleTurnedDndOn = false
        }

        root.scheduleWindowWasActive = active
    }

    property var dndScheduleTimer: Timer {
        interval: 20000
        repeat: true
        running: root.settings.dndScheduleEnabled
        triggeredOnStart: true

        onTriggered: root.evaluateDndSchedule()
    }

    function refreshDndState() {
        if (dndQueryProcess.running)
            return

        dndQueryProcess.command =
            root.settings.controlCentreDndQueryCommand

        dndQueryProcess.running = true
    }

    function toggleDnd() {
        if (root.dndBusy)
            return

        root.dndToggleProcess.command =
            root.settings.controlCentreDndToggleCommand

        root.dndToggleProcess.running = true
    }

    // =================================
    // CAFFEINE
    // =================================

    function toggleCaffeine() {

        if (caffeineProcess.running) {
            root.caffeineAutoStopTimer.stop()
            root.caffeineStopRequested = true
            caffeineProcess.running = false
            return
        }

        root.caffeineStopRequested = false

        caffeineProcess.command =
            root.settings.controlCentreCaffeineCommand

        caffeineProcess.running = true

        // Optional automatic stop (Settings > Control Centre).
        const minutes = Number(root.settings.caffeineAutoStopMinutes)

        if (minutes > 0) {
            root.caffeineAutoStopTimer.interval = minutes * 60 * 1000
            root.caffeineAutoStopTimer.restart()
        }
    }

    property var caffeineAutoStopTimer: Timer {
        repeat: false

        onTriggered: {
            if (caffeineProcess.running) {
                root.caffeineStopRequested = true
                caffeineProcess.running = false
            }
        }
    }

    // =================================
    // SCREENSHOT
    // =================================

    function captureScreenshot() {
        if (screenshotProcess.running)
            return

        root.lastError = ""

        screenshotProcess.environment = ({
            OUTPUT_DIR:
                root.settings.controlCentreScreenshotDirectory
        })

        screenshotProcess.command =
            root.settings.controlCentreScreenshotCommand

        screenshotProcess.running = true
    }

    // =================================
    // SCREEN RECORDING
    // =================================

    function toggleRecording() {

        // Cancel countdown.
        if (recordingCountdown > 0) {
            root.recordingCountdownTimer.stop()
            recordingCountdown = 0
            return
        }

        // Cancel microphone preparation.
        if (recordingSourceProcess.running) {
            recordingSourceStopRequested = true
            recordingSourceProcess.signal(2)
            return
        }

        // Stop active recording.
        if (recordingProcess.running) {
            recordingStopRequested = true

            recordingProcess.signal(
                root.settings.controlCentreRecordingStopSignal
            )

            return
        }

        // Start countdown.
        root.lastError = ""
        recordingCountdown = 3
        root.recordingCountdownTimer.start()
    }

    function beginRecording() {

        root.lastError = ""

        // Resolve microphone only when enabled.
        if (root.settings.controlCentreRecordingMicEnabled) {

            root.recordingSourceStopRequested = false

            root.recordingSourceProcess.command = [
                "pactl",
                "get-default-source"
            ]

            root.recordingSourceProcess.running = true

            return
        }

        root.startRecordingProcess("")
    }

    function startRecordingProcess(audioSource) {

        recordingStopRequested = false

        recordingProcess.environment = ({
            OUTPUT_DIR:
                root.settings.controlCentreRecordingDirectory,

            RECORD_MIC:
                root.settings.controlCentreRecordingMicEnabled
                ? "1"
                : "0",

            RECORDING_AUDIO_SOURCE: audioSource
        })

        recordingProcess.command =
            root.settings.controlCentreRecordingCommand

        recordingProcess.running = true
    }

    function setRecordingMicEnabled(enabled) {
        if (root.recordingBusy)
            return false

        root.settings.controlCentreRecordingMicEnabled = enabled
        return true
    }

    // =================================
    // LOCALSEND
    // =================================

    function openLocalSend() {

        localSendProcess.command =
            root.settings.controlCentreLocalSendCommand

        localSendProcess.startDetached()
    }

    // =================================
    // DND QUERY PROCESS
    // =================================

    property var dndQueryProcess: Process {

        id: dndQueryProcessObject

        stdout: StdioCollector {
            id: dndModeOutput
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode === 0) {
                root.updateDndState(
                    dndModeOutput.text
                )
            } else {
                root.reportError(
                    "DND",
                    "Unable to read Mako modes."
                )
            }
        }
    }

    // =================================
    // DND TOGGLE PROCESS
    // =================================

    property var dndToggleProcess: Process {

        id: dndToggleProcessObject

        stderr: StdioCollector {
            id: dndToggleError
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode === 0) {
                root.refreshDndState()
            } else {
                root.reportError(
                    "DND",
                    String(dndToggleError.text)
                )
            }
        }
    }

    // =================================
    // CAFFEINE PROCESS
    // =================================

    property var caffeineProcess: Process {

        id: caffeineProcessObject

        onExited: (exitCode, exitStatus) => {

            if (
                !root.caffeineStopRequested
                && exitCode !== 0
            ) {
                root.reportError(
                    "Caffeine",
                    "Unable to acquire idle inhibition."
                )
            }

            root.caffeineStopRequested = false
            root.caffeineAutoStopTimer.stop()
        }
    }

    // =================================
    // SCREENSHOT PROCESS
    // =================================

    // A screenshot was saved (the ringtone service plays the shutter).
    signal screenshotTaken()

    property var screenshotProcess: Process {

        id: screenshotProcessObject

        stderr: StdioCollector {
            id: screenshotError
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode === 0)
                root.screenshotTaken()
            if (exitCode !== 0) {
                root.reportError(
                    "Screenshot",
                    String(screenshotError.text)
                )
            }
        }
    }

    // =================================
    // LOCALSEND PROCESS
    // =================================

    property var localSendProcess: Process {}

    // =================================
    // INITIALIZATION / CLEANUP
    // =================================

    Component.onCompleted: {
        refreshDndState()
    }

    Component.onDestruction: {

        if (recordingProcess.running) {
            recordingProcess.signal(
                settings.controlCentreRecordingStopSignal
            )
        }

        if (caffeineProcess.running) {
            caffeineProcess.running = false
        }
    }
}
