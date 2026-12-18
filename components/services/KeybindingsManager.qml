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
        root.report("Suggested shortcuts applied.", false)
        root.bindingsEdited(Keybindings.suggested())
    }

    function clearAll() {
        root.report("All shortcuts removed.", false)
        root.bindingsEdited("{}")
    }

    function run(commands) {
        root.queue = root.queue.concat(commands)
        root.next()
    }

    function next() {
        if (hyprctl.running || root.queue.length === 0)
            return

        hyprctl.command = root.queue[0]
        root.queue = root.queue.slice(1)
        hyprctl.running = true
    }

    function sync() {
        if (!root.ready)
            return

        confFile.setText(Keybindings.confText(root.bindings, root.ipcPrefix))

        root.run(Keybindings.liveCommands(root.applied, root.bindings, root.ipcPrefix))
        root.applied = root.bindings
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
        root.run(Keybindings.startupCommands(root.bindings, root.ipcPrefix))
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

    property var hyprctl: Process {
        stdout: StdioCollector {
            id: hyprctlOutput
        }

        stderr: StdioCollector {
            id: hyprctlError
        }

        onExited: (exitCode, exitStatus) => {
            if (!Keybindings.evalSucceeded(exitCode, hyprctlOutput.text)) {
                const detail =
                    String(hyprctlOutput.text || hyprctlError.text || "").trim()

                root.report(
                    "Hyprland did not accept the shortcut"
                    + (detail ? " (" + detail + ")" : "")
                    + ". It needs Hyprland 0.55+ with a Lua config. The shortcut is saved.",
                    true
                )

                // Skip the rest: the same failure would repeat.
                root.queue = []
                return
            }

            root.next()
        }
    }
}
