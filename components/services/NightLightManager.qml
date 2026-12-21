import QtQuick
import Quickshell.Io
import "../data/Displays.js" as Displays

// Night light (Settings > Display): a warmer screen, always or from a start
// to an end time, with hyprsunset.
//
//   * If hyprsunset already runs (started by the user's own config), it is
//     driven through its socket (`hyprctl hyprsunset temperature N` and
//     `identity`); otherwise DynoShell starts its own `hyprsunset -t N` while
//     the night light is on and stops it when it goes off.
//   * Nothing runs while the night light is off. With a schedule, one timer
//     waits for the next start or end (at most 10 minutes at a time, because
//     a timer does not count while the computer sleeps).
Item {
    id: root

    width: 0
    height: 0
    visible: false

    property bool turnedOn: false
    // "always" or "schedule".
    property string mode: "always"
    property string from: "20:00"
    property string to: "07:00"
    property int temperature: 4000

    // True inside the scheduled hours.
    property bool inHours: false
    readonly property bool active: root.turnedOn && (root.mode === "always" || root.inHours)

    // hyprsunset state: not installed, or the user's own one is driven.
    property bool missing: false
    property bool external: false
    property string problem: ""

    // Tests use a shorter longest wait.
    property int longestWaitMs: 600000

    readonly property int appliedTemperature: Displays.clampTemperature(root.temperature)

    function evaluate() {
        if (!root.turnedOn || root.mode !== "schedule") {
            schedule.stop()
            root.inHours = false
            return
        }

        const now = new Date()
        root.inHours = Displays.inSchedule(now.getHours() * 60 + now.getMinutes(), root.from, root.to)

        const wait = Displays.msUntilChange(now, root.from, root.to)
        if (wait < 0) {
            schedule.stop()
            return
        }
        schedule.interval = Math.min(wait, root.longestWaitMs)
        schedule.restart()
    }

    // Turning on looks again for the user's own hyprsunset (it may have
    // started or stopped since); a warmth change only talks to it.
    function apply(turningOn) {
        if (root.active) {
            if (own.running || (root.external && !turningOn)) {
                root.send(Displays.temperatureCommand(root.appliedTemperature))
            } else if (!finder.running) {
                root.external = false
                finder.running = true
            }
            return
        }

        if (own.running)
            own.running = false
        else if (root.external)
            root.send(Displays.IDENTITY_COMMAND)
    }

    function send(command) {
        ipc.queued = command
        if (!ipc.running) {
            ipc.command = command
            ipc.queued = []
            ipc.running = true
        }
    }

    onActiveChanged: root.apply(true)
    onAppliedTemperatureChanged: if (root.active) tempDebounce.restart()
    onTurnedOnChanged: root.evaluate()
    onModeChanged: root.evaluate()
    onFromChanged: root.evaluate()
    onToChanged: root.evaluate()

    Component.onCompleted: {
        root.evaluate()
        if (root.active)
            root.apply(true)
    }

    Timer {
        id: schedule
        repeat: false
        onTriggered: root.evaluate()
    }

    // A slider drag sends one change at the end.
    Timer {
        id: tempDebounce
        interval: 200
        onTriggered: root.apply(false)
    }

    Process {
        id: finder

        command: ["pgrep", "-x", "hyprsunset"]

        onExited: (exitCode, exitStatus) => {
            root.external = exitCode === 0
            if (!root.active)
                return
            if (root.external) {
                root.send(Displays.temperatureCommand(root.appliedTemperature))
            } else {
                own.command = Displays.startCommand(root.appliedTemperature)
                own.running = true
            }
        }
    }

    function checkOwnStartFailed() {
        if (own.running || own.exitSeen || !root.active || root.external)
            return
        own.exitSeen = true
        root.missing = true
        root.problem = "hyprsunset is not installed. Install it to use the night light."
        console.warn("[NightLight]", root.problem)
    }

    Process {
        id: own

        stderr: StdioCollector { id: ownErrors }

        // True once this run sent `exited`. Quickshell sends none for a
        // program that cannot be started (not installed): it only stops
        // running, which is then reported as missing (R53).
        property bool exitSeen: false

        onRunningChanged: {
            if (running) {
                own.exitSeen = false
                root.missing = false
                root.problem = ""
            } else {
                Qt.callLater(root.checkOwnStartFailed)
            }
        }

        onExited: (exitCode, exitStatus) => {
            own.exitSeen = true
            if (!root.active)
                return
            // It stopped while it should run: say why, do not loop.
            root.missing = exitCode === 127
            root.problem = exitCode === 127
                ? "hyprsunset is not installed. Install it to use the night light."
                : "hyprsunset stopped" + (String(ownErrors.text || "").trim() !== "" ? ": " + String(ownErrors.text).trim().split("\n").slice(-1)[0] : ".")
            console.warn("[NightLight]", root.problem)
        }
    }

    Process {
        id: ipc

        property var queued: []

        stdout: StdioCollector { id: ipcOutput }

        onExited: (exitCode, exitStatus) => {
            const reply = String(ipcOutput.text || "").trim()
            if (exitCode !== 0 || /invalid|could not|error/i.test(reply)) {
                root.problem = "hyprsunset did not accept the change" + (reply !== "" ? ": " + reply : ".")
                console.warn("[NightLight]", root.problem)
            } else {
                root.problem = ""
            }
            if (ipc.queued.length > 0) {
                ipc.command = ipc.queued
                ipc.queued = []
                ipc.running = true
            }
        }
    }
}
