import QtQuick
import Quickshell.Io
import "../data/Keybindings.js" as Keybindings

// Shell keyboard shortcuts. The stored text (a preference) is the source of
// truth. Every change is
//   1. written to <config>/keybinds.conf, which hyprland.conf can `source`
//      so the shortcuts survive a Hyprland reload, and
//   2. applied to the running Hyprland with `hyprctl keyword bind/unbind`.
QtObject {
    id: root

    // JSON text from the preferences.
    property string bindingsText: "{}"

    // Set once the config directory exists.
    property bool ready: false
    property string configDirectory: ""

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

        confFile.setText(Keybindings.confText(root.bindings))

        root.run(Keybindings.liveCommands(root.applied, root.bindings))
        root.applied = root.bindings
    }

    onBindingsChanged: root.sync()

    onReadyChanged: {
        if (!root.ready)
            return

        // First time: unbind before bind in case a sourced file set them.
        confFile.setText(Keybindings.confText(root.bindings))
        root.run(Keybindings.startupCommands(root.bindings))
        root.applied = root.bindings
    }

    property var confFile: FileView {
        path: root.configDirectory + "/keybinds.conf"

        atomicWrites: true
    }

    property var hyprctl: Process {
        stderr: StdioCollector {
            id: hyprctlError
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.report(
                    String(hyprctlError.text || "").trim()
                    || "hyprctl failed; shortcuts are saved but not applied live.",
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
