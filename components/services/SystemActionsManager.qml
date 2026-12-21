
import QtQuick
import Quickshell.Io

QtObject {
    id: root

    required property var settings

    // DynoShell's lock screen (LockScreenManager). While it is enabled, the
    // "lock" action locks with it instead of running the lock command.
    property var lockScreen: null

    // CapabilityManager (optional). A detached command cannot report that its
    // program is missing (it fails without a word), so known programs are
    // checked first.
    property var capabilities: null

    // =================================
    // SERVICE STATE
    // =================================

    property bool busy: false
    property string activeAction: ""
    property string lastError: ""

    signal actionFinished(
        string action,
        bool success,
        string message
    )

    signal actionDispatched(string action)

    // =================================
    // COMMAND RESOLUTION
    // =================================

    function commandForAction(action) {

        const commands =
            root.settings.controlCentreSystemCommands

        if (!commands)
            return []

        const command = commands[action]

        if (!Array.isArray(command) || command.length === 0)
            return []

        if (command.some(arg => typeof arg !== "string" || arg.length === 0))
            return []

        return command.slice()
    }

    // =================================
    // ACTION EXECUTION
    // =================================

    function runAction(action) {

        const supportedActions = [
            "shutdown",
            "reboot",
            "logout",
            "lock",
            "suspend"
        ]

        if (supportedActions.indexOf(action) === -1) {
            root.lastError = "Unsupported system action."
            return false
        }

        if (action === "lock" && root.lockScreen && root.lockScreen.enabled)
            return root.lockScreen.lock()

        // Settings > Power: lock first, then sleep once the lock screen is up
        // (or after a few seconds if it does not come).
        if (
            action === "suspend"
            && root.lockBeforeSuspend
            && !root.lockTried
            && root.lockScreen
            && root.lockScreen.enabled
            && !root.lockScreen.active
        ) {
            if (root.suspendAfterLock)
                return true
            // Set first: the lock screen may report "active" inside lock().
            root.suspendAfterLock = true
            root.lockWait.start()
            if (root.lockScreen.lock()) {
                if (root.lockScreen.active)
                    Qt.callLater(root.suspendNow)
                return true
            }
            root.suspendAfterLock = false
            root.lockWait.stop()
        }

        if (root.busy) {
            root.lastError = "Another system action is running."
            return false
        }

        const command = root.commandForAction(action)

        if (command.length === 0) {
            root.lastError =
                "No valid command configured for " + action

            return false
        }

        if (root.capabilities && root.capabilities.isMissing(command[0])) {
            root.lastError = action === "lock"
                ? command[0] + " is not installed. Install it, or turn on Settings > Lock Screen to use DynoShell's own lock screen."
                : command[0] + " is not installed, so this cannot run."

            return false
        }

        root.lastError = ""

        // ---------------------------------
        // DETACHED SESSION ACTIONS
        // ---------------------------------

        // These commands can outlive Quickshell.
        // They must not be terminated when the
        // compositor or shell exits.

        if (action === "lock" || action === "logout") {

            root.detachedProcess.command = command
            root.detachedProcess.startDetached()

            root.actionDispatched(action)

            return true
        }

        // ---------------------------------
        // SYSTEM POWER ACTIONS
        // ---------------------------------

        root.activeAction = action
        root.busy = true

        root.trackedProcess.command = command
        root.trackedProcess.running = true

        return true
    }

    // =================================
    // TRACKED PROCESS
    // =================================

    // Called after the process stopped: still busy means no `exited` came,
    // so the program never started.
    function checkStartFailed() {
        if (!root.busy || root.trackedProcess.running)
            return

        const action = root.activeAction
        const program = (root.trackedProcess.command || [])[0] || action
        const message = action + " failed: " + program + " could not be started (is it installed?)"

        root.busy = false
        root.activeAction = ""
        root.lastError = message
        console.warn("[SystemActions]", message)
        root.actionFinished(action, false, message)
    }

    // Explicit object property.
    // QtObject has no default child property.

    property var trackedProcess: Process {
        id: trackedProcessObject

        stderr: StdioCollector {
            id: errorOutput
        }

        // A program that cannot be started (not installed) only reports that
        // it is not running: Quickshell sends no `exited` then. Without this
        // the action stayed busy and every later power action was refused.
        onRunningChanged: {
            if (!running)
                Qt.callLater(root.checkStartFailed)
        }

        onExited: (exitCode, exitStatus) => {

            const completedAction = root.activeAction

            root.busy = false
            root.activeAction = ""

            if (exitCode === 0) {

                root.lastError = ""

                root.actionFinished(
                    completedAction,
                    true,
                    ""
                )

            } else {

                const details =
                    String(errorOutput.text || "").trim()

                const message =
                    details.length > 0
                    ? details
                    : completedAction
                        + " failed with exit code "
                        + exitCode

                root.lastError = message

                console.warn(
                    "[SystemActions]",
                    message
                )

                root.actionFinished(
                    completedAction,
                    false,
                    message
                )
            }
        }
    }

    // =================================
    // LOCK BEFORE SLEEP
    // =================================

    property bool lockBeforeSuspend: false
    property bool suspendAfterLock: false
    property bool lockTried: false

    function suspendNow() {
        if (!root.suspendAfterLock)
            return
        root.suspendAfterLock = false
        root.lockWait.stop()
        root.lockTried = true
        root.runAction("suspend")
        root.lockTried = false
    }

    property var lockWait: Timer {
        interval: 3000
        onTriggered: root.suspendNow()
    }

    property var lockWatch: Connections {
        target: root.lockScreen
        ignoreUnknownSignals: true

        function onActiveChanged() {
            if (root.lockScreen.active)
                root.suspendNow()
        }
    }

    // =================================
    // DETACHED PROCESS
    // =================================

    property var detachedProcess: Process {}
}
