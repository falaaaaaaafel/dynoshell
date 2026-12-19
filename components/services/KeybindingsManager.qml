import QtQuick
import Quickshell.Io
import Quickshell.Hyprland
import "../data/Keybindings.js" as Keybindings

// Shell keyboard shortcuts for Hyprland with a Lua config (0.55+). The stored
// text (a preference) is the source of truth. Every change is
//   1. written to <config>/keybinds.lua, which hyprland.lua can load, and
//   2. applied to the running Hyprland with `hyprctl eval` (hl.bind/hl.unbind).
// `hyprctl keyword` does not work with a Lua config, and a failed eval can
// still exit 0, so success is decided from hyprctl's output ("ok").
//
// A Hyprland reload discards runtime binds; the `configreloaded` event makes
// the manager bind everything again, so shortcuts survive a reload even if
// keybinds.lua is not loaded from hyprland.lua.
//
// If a hyprctl call fails or hangs, what Hyprland holds is unknown. The manager
// then remembers `needsResync`, shows the error with a retry, and the next
// change (or the retry) unbinds and binds EVERYTHING again instead of sending
// a diff against a state that never happened.
QtObject {
    id: root

    // JSON text from the preferences.
    property string bindingsText: "{}"

    // Set once the config directory exists.
    property bool ready: false
    property string configDirectory: ""

    // Location of this shell's shell.qml and the config home: they decide
    // which Quickshell instance a shortcut talks to (qs -c name / qs -p path).
    property string shellQmlPath: ""
    property string configHome: ""

    readonly property var ipcPrefix:
        Keybindings.ipcPrefix(root.shellQmlPath, root.configHome)

    readonly property string luaFilePath:
        root.configDirectory + "/keybinds.lua"

    property string status: ""
    property bool statusIsError: false

    signal bindingsEdited(string text)

    readonly property var bindings:
        Keybindings.parseBindings(root.bindingsText)

    readonly property var actions: Keybindings.ACTIONS

    // What the running Hyprland was last told.
    property var applied: ({})

    property var queue: []

    // Every shortcut this shell has handed to Hyprland in this session (only
    // grows): a full re-apply unbinds those that are no longer wanted.
    property var touched: ({})

    // True after a failed or timed-out hyprctl call: `applied` is not trusted.
    property bool needsResync: false

    // A hyprctl call that has not answered by then is given up (it would block
    // every later shortcut change).
    property int commandTimeoutMs: 8000

    function report(message, isError) {
        root.status = message
        root.statusIsError = isError === true
    }

    function specFor(id) {
        return root.bindings[id] || ""
    }

    function setBinding(id, input) {
        const result = Keybindings.setBinding(root.bindingsText, id, input)

        if (!result.ok) {
            root.report(result.error, true)
            return false
        }

        root.report("", false)
        root.bindingsEdited(result.text)
        return true
    }

    function useSuggested() {
        const result = Keybindings.applySuggested(root.bindingsText)

        root.report(
            result.skipped.length === 0
            ? "Suggested shortcuts applied."
            : "Suggested shortcuts applied, except "
              + result.skipped.join(", ")
              + " (its keys are already used by another action).",
            false
        )

        root.bindingsEdited(result.text)
    }

    function clearAll() {
        root.report("All shortcuts removed.", false)
        root.bindingsEdited("{}")
    }

    function run(commands) {
        root.queue = root.queue.concat(commands)
        root.next()
    }

    // The call that is running now (null when idle). Every call is its own
    // Process, so one that was given up on can never be mistaken for the next.
    property var current: null

    function next() {
        if (root.current !== null || root.queue.length === 0)
            return

        const call = callTemplate.createObject(root, { command: root.queue[0] })

        root.queue = root.queue.slice(1)
        root.current = call

        root.watchdog.restart()
        call.running = true
    }

    function callExited(call, exitCode, output, errorText) {
        // A call that was given up on (see the watchdog) reports nothing.
        if (call !== root.current) {
            call.destroy(100)
            return
        }

        root.watchdog.stop()
        root.current = null
        call.destroy(100)

        if (!Keybindings.evalSucceeded(exitCode, output)) {
            const detail = String(output || errorText || "").trim()

            root.fail(
                "Hyprland did not accept the shortcut"
                + (detail ? " (" + detail + ")" : "")
                + ". It needs Hyprland 0.55+ with a Lua config. The shortcut is saved; fix the problem and press Try again."
            )

            return
        }

        if (root.queue.length === 0 && root.needsResync) {
            root.needsResync = false
            root.report("Shortcuts applied.", false)
        }

        root.next()
    }

    function sync() {
        if (!root.ready)
            return

        // After a failure the state of Hyprland is unknown: redo everything.
        if (root.needsResync) {
            root.applyAll()
            return
        }

        confFile.setText(Keybindings.confText(root.bindings, root.ipcPrefix))

        root.touch(root.applied)
        root.touch(root.bindings)

        root.run(Keybindings.liveCommands(root.applied, root.bindings, root.ipcPrefix))
        root.applied = root.bindings
    }

    function touch(bindings) {
        const merged = Object.assign({}, root.touched, Keybindings.specSet(bindings))

        root.touched = merged
    }

    // "Try again" in Settings: binds everything once more.
    function retry() {
        if (root.ready)
            root.applyAll()
    }

    // A hyprctl call failed or hung: drop the rest (the same failure would
    // repeat) and remember that Hyprland's binds are unknown.
    function fail(message) {
        root.queue = []
        root.needsResync = true
        root.report(message, true)
    }

    onBindingsChanged: root.sync()

    onReadyChanged: {
        if (!root.ready)
            return

        // First time: unbind before bind in case a sourced file set them.
        root.applyAll()
    }

    // Writes the file and binds everything (start, or after a reload).
    function applyAll() {
        confFile.setText(Keybindings.confText(root.bindings, root.ipcPrefix))

        root.touch(root.bindings)

        // Whatever was still queued is replaced by the full set.
        root.queue = []

        const commands =
            Keybindings.resyncCommands(root.touched, root.bindings, root.ipcPrefix)

        if (commands.length === 0 && root.current === null) {
            // Nothing to send, so nothing can fail: the state is known.
            root.needsResync = false
        }

        root.run(commands)
        root.applied = root.bindings
    }

    // Hyprland discards runtime binds when its config is reloaded.
    property var reloadWatcher: Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (root.ready && event.name === "configreloaded")
                root.applyAll()
        }
    }

    property var confFile: FileView {
        path: root.luaFilePath

        atomicWrites: true
    }

    property Component callTemplate: Component {
        Process {
            id: call

            stdout: StdioCollector {
                id: callOutput
            }

            stderr: StdioCollector {
                id: callError
            }

            onExited: (exitCode, exitStatus) =>
                root.callExited(call, exitCode, callOutput.text, callError.text)
        }
    }

    property var watchdog: Timer {
        interval: root.commandTimeoutMs
        repeat: false

        onTriggered: {
            const stuck = root.current

            if (stuck === null)
                return

            // Give up on it: ask it to stop, and forget it.
            root.current = null
            stuck.running = false
            stuck.destroy(2000)

            root.fail(
                "Hyprland did not answer within "
                + Math.round(root.commandTimeoutMs / 1000)
                + " seconds. The shortcut is saved; press Try again."
            )
        }
    }
}
