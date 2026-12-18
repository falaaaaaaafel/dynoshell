
import QtQuick
import Quickshell.Io

QtObject {
    id: root

    required property var settings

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
    // SETTINGS ENTRY POINT
    // =================================

    function openSettingsEditor() {

        const settingsUrl = root.settings.settingsEditorUrl

        if (!settingsUrl) {
            root.lastError = "Settings source URL is unavailable."
            return false
        }

        root.settingsEditorProcess.command = [
            "xdg-open",
            settingsUrl.toString()
        ]

        root.settingsEditorProcess.startDetached()
        return true
    }

    // =================================
    // SETTINGS EDITOR PROCESS
    // =================================

    // Kept separate from lock/logout processes so launching the editor
    // cannot replace a safety-critical detached system action.
    property var settingsEditorProcess: Process {}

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
            "lock"
        ]

        if (supportedActions.indexOf(action) === -1) {
            root.lastError = "Unsupported system action."
            return false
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

    // Explicit object property.
    // QtObject has no default child property.

    property var trackedProcess: Process {
        id: trackedProcessObject

        stderr: StdioCollector {
            id: errorOutput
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
    // DETACHED PROCESS
    // =================================

    property var detachedProcess: Process {}
}
