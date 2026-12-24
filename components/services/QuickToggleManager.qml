
import QtQuick
import Quickshell.Io
import "../data/DndSchedule.js" as DndSchedule
import "../data/Recording.js" as Recording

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

    // wf-recorder can ignore the stop request. With the microphone on it always
    // does (its PulseAudio reader never ends), so it is ended sooner and that is
    // not reported as a problem. After the grace it gets SIGTERM, then SIGKILL.
    property int recordingStopGraceMs: 5000
    property int recordingMicStopGraceMs: 2000
    property int recordingKillGraceMs: 2000
    property int recordingMicKillGraceMs: 1000
    property bool recordingForced: false
    property bool recordingWithMic: false

    property var recordingProcess: Command {

        stdout: StdioCollector {
            id: recordingOutput
        }

        stderr: StdioCollector {
            id: recordingError
        }

        onExited: (exitCode, exitStatus) => {
            root.recordingStopTimer.stop()

            if (!root.recordingStopRequested && exitCode !== 0) {
                root.reportError("Screen Recording", String(recordingError.text))
            } else {
                root.showRecordingNotice(Recording.noticeCommand(
                    Recording.savedPath(recordingOutput.text), root.recordingForced, root.recordingWithMic))
            }

            root.recordingStopRequested = false
            root.recordingForced = false
        }
    }

    property var recordingStopTimer: Timer {
        repeat: false
        onTriggered: {
            if (!root.recordingProcess.running)
                return
            if (root.recordingForced) {
                if (root.recordingWithMic)
                    console.info("[QuickToggle] Screen Recording: ending wf-recorder with SIGKILL.")
                else
                    root.reportError("Screen Recording", "wf-recorder ignored SIGTERM; ending it with SIGKILL.")
                root.recordingProcess.signal(9)
                return
            }
            root.recordingForced = true
            if (root.recordingWithMic)
                console.info("[QuickToggle] Screen Recording: wf-recorder with the microphone did not stop by itself; ending it.")
            else
                root.reportError("Screen Recording", "wf-recorder did not stop within "
                    + root.recordingStopGraceMs + " ms; asking it to quit.")
            root.recordingProcess.signal(15)
            interval = root.recordingWithMic ? root.recordingMicKillGraceMs : root.recordingKillGraceMs
            start()
        }
    }

    property var recordingNoticeProcess: Command {
        stderr: StdioCollector {
            id: recordingNoticeError
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 127)
                root.reportError("Screen Recording", "notify-send is not installed, so the saved-recording notice cannot be shown.")
            else if (exitCode !== 0)
                root.reportError("Screen Recording", "The saved-recording notice could not be shown: "
                    + (String(recordingNoticeError.text || "").trim() || "notify-send failed."))
        }
    }

    function showRecordingNotice(command) {
        if (recordingNoticeProcess.running)
            return
        recordingNoticeProcess.command = command
        recordingNoticeProcess.running = true
    }


    property var recordingSourceProcess: Command {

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

            const source = String(recordingSourceOutput.text || "").trim()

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

    readonly property bool recordingBusy: recordingPending || recordingProcess.running

    readonly property bool caffeineEnabled: caffeineProcess.running

    readonly property bool screenshotBusy: screenshotProcess.running

    readonly property bool recordingActive: recordingProcess.running

    // Stop was pressed and wf-recorder is still finishing the file.
    readonly property bool recordingStopping: recordingStopRequested && recordingProcess.running

    readonly property bool recordingMicEnabled: settings.controlCentreRecordingMicEnabled

    // =================================
    // ERROR HANDLING
    // =================================

    function reportError(action, message) {
        console.warn("[QuickToggle]", action, message)
    }

    // =================================
    // DND
    // =================================

    function updateDndState(output) {
        const state = DndSchedule.state(output, root.settings.controlCentreDndMode)

        root.scheduleTurnedDndOn = state.bySchedule
        root.dndEnabled = state.on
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
            // Switched off while it was at work: it takes back what it did.
            if (root.scheduleTurnedDndOn && !root.dndBusy)
                root.setDnd(false, false)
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

        // Also when DynoShell was not there as the window ended.
        if (!active && root.scheduleTurnedDndOn)
            root.setDnd(false, false)
        else if (active && !root.scheduleWindowWasActive && !root.dndEnabled)
            root.setDnd(true, true)

        root.scheduleWindowWasActive = active
    }

    readonly property bool scheduleOn: root.settings.dndScheduleEnabled
    onScheduleOnChanged: {
        if (!root.scheduleOn)
            root.evaluateDndSchedule()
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

        dndQueryProcess.command = root.settings.controlCentreDndQueryCommand

        dndQueryProcess.running = true
    }

    function toggleDnd() {
        root.setDnd(!root.dndEnabled, false)
    }

    function setDnd(on, bySchedule) {
        if (root.dndBusy)
            return

        root.dndToggleProcess.command = DndSchedule.command(root.settings.controlCentreDndMode, on, bySchedule)

        root.dndToggleProcess.running = true
    }

    // Mako was started again and forgot its modes; quiet stays quiet.
    function daemonStarted() {
        if (root.dndEnabled)
            root.setDnd(true, root.scheduleTurnedDndOn)
        else
            root.refreshDndState()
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

        caffeineProcess.command = root.settings.controlCentreCaffeineCommand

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

        screenshotProcess.environment = ({
            OUTPUT_DIR: root.settings.controlCentreScreenshotDirectory
        })

        screenshotProcess.command = root.settings.controlCentreScreenshotCommand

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

        // Stop active recording. A second press while it finishes does nothing.
        if (recordingProcess.running) {
            if (recordingStopRequested)
                return
            recordingStopRequested = true
            recordingForced = false
            recordingProcess.signal(root.settings.controlCentreRecordingStopSignal)
            recordingStopTimer.interval = recordingWithMic ? root.recordingMicStopGraceMs : root.recordingStopGraceMs
            recordingStopTimer.start()
            return
        }

        // Start countdown.
        recordingCountdown = 3
        root.recordingCountdownTimer.start()
    }

    function beginRecording() {

        // Resolve microphone only when enabled.
        if (root.settings.controlCentreRecordingMicEnabled) {

            root.recordingSourceStopRequested = false

            root.recordingSourceProcess.command = ["pactl", "get-default-source"]

            root.recordingSourceProcess.running = true

            return
        }

        root.startRecordingProcess("")
    }

    function startRecordingProcess(audioSource) {

        recordingStopRequested = false
        recordingWithMic = audioSource !== ""

        recordingProcess.environment = ({
            OUTPUT_DIR:
                root.settings.controlCentreRecordingDirectory,

            RECORD_MIC:
                root.settings.controlCentreRecordingMicEnabled
                ? "1"
                : "0",

            RECORDING_AUDIO_SOURCE: audioSource
        })

        recordingProcess.command = root.settings.controlCentreRecordingCommand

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

        localSendProcess.command = root.settings.controlCentreLocalSendCommand

        localSendProcess.startDetached()
    }

    // =================================
    // DND QUERY PROCESS
    // =================================

    property var dndQueryProcess: Command {


        stdout: StdioCollector {
            id: dndModeOutput
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode === 0) {
                root.updateDndState(dndModeOutput.text)
            } else {
                root.reportError("DND", "Unable to read Mako modes.")
            }
        }
    }

    // =================================
    // DND TOGGLE PROCESS
    // =================================

    property var dndToggleProcess: Command {


        stderr: StdioCollector {
            id: dndToggleError
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode === 0) {
                root.refreshDndState()
            } else {
                root.reportError("DND", String(dndToggleError.text))
            }
        }
    }

    // =================================
    // CAFFEINE PROCESS
    // =================================

    property var caffeineProcess: Command {


        onExited: (exitCode, exitStatus) => {

            if (
                !root.caffeineStopRequested
                && exitCode !== 0
            ) {
                root.reportError("Caffeine", "Unable to acquire idle inhibition.")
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

    property var screenshotProcess: Command {


        stderr: StdioCollector {
            id: screenshotError
        }

        onExited: (exitCode, exitStatus) => {

            if (exitCode === 0)
                root.screenshotTaken()
            if (exitCode !== 0) {
                root.reportError("Screenshot", String(screenshotError.text))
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
            recordingProcess.signal(settings.controlCentreRecordingStopSignal)
        }

        if (caffeineProcess.running) {
            caffeineProcess.running = false
        }
    }
}
