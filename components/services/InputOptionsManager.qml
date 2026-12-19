import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import "../data/InputSettings.js" as InputSettings

// Keyboard, mouse and touchpad options (Settings > Keyboard, Mouse & Touchpad).
//
//   * The options a person changed are stored as JSON text in a preference
//     (`optionsText`); nothing else is stored.
//   * They are written to <config>/input-options.lua, which hyprland.lua can load,
//     and applied to the running Hyprland with `hyprctl eval` (Lua config,
//     0.55+). A removed option is dropped with `hyprctl reload`, because a
//     running Hyprland cannot "unset" one value.
//   * The real values come from `hyprctl getoption`, so a control shows what
//     Hyprland uses even when the person never changed it here.
//   * Nothing in the user's own Hyprland config is modified.
//
// A Hyprland reload discards what was applied at run time; the
// `configreloaded` event makes the manager apply it again.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // JSON text of the changed options (bound to a preference in shell.qml).
    property string optionsText: "{}"

    // DynoShell's config directory (the Lua file is written there).
    property string configDirectory: ""

    // True once the config directory exists.
    property bool ready: false

    // A call that has not answered by then is given up.
    property int commandTimeoutMs: 6000

    signal optionsEdited(string text)

    readonly property string luaFilePath: root.configDirectory + "/input-options.lua"

    // What the person changed, and what Hyprland really uses.
    readonly property var values: InputSettings.parse(root.optionsText)
    property var hyprValues: ({})

    // What a control shows.
    readonly property var effective: InputSettings.effective(root.values, root.hyprValues)

    readonly property int changedCount: InputSettings.count(root.values)

    property string status: ""
    property bool statusIsError: false
    property bool busy: false

    // Steps still to run, and the one running ({ command, label }).
    property var queue: []
    property var step: null

    // True when an option was removed and Hyprland must reload to forget it.
    property bool reloadPending: false

    // "" normally; "reloading" while Hyprland reloads and "reading" while the
    // values are read again afterwards. After a reload what Hyprland holds is
    // the person's own config again, so the Lua is built only from that.
    property string phase: ""

    // =================================
    // EDITING
    // =================================

    function setOption(key, value) {
        const next = InputSettings.withValue(root.values, key, value)

        if (InputSettings.serialize(next) === InputSettings.serialize(root.values))
            return false

        root.optionsEdited(InputSettings.serialize(next))
        root.scheduleApply()

        return true
    }

    // Back to what the person's own Hyprland config says for one option.
    function resetOption(key) {
        if (!Object.prototype.hasOwnProperty.call(root.values, key))
            return false

        root.optionsEdited(InputSettings.serialize(InputSettings.withoutValue(root.values, key)))
        root.reloadPending = true
        root.scheduleApply()

        return true
    }

    // Back to the person's own config for a list of options (one page's worth).
    function resetOptions(keys) {
        let next = root.values
        let any = false

        for (const key of keys) {
            if (Object.prototype.hasOwnProperty.call(next, key)) {
                next = InputSettings.withoutValue(next, key)
                any = true
            }
        }

        if (!any)
            return false

        root.optionsEdited(InputSettings.serialize(next))
        root.reloadPending = true
        root.scheduleApply()

        return true
    }

    function resetAll() {
        if (root.changedCount === 0)
            return false

        root.optionsEdited("{}")
        root.reloadPending = true
        root.scheduleApply()

        return true
    }

    // =================================
    // APPLYING
    // =================================

    function scheduleApply() {
        if (root.ready)
            applyTimer.restart()
    }

    // One batch for a burst of edits (a slider drag).
    Timer {
        id: applyTimer

        interval: 250
        repeat: false

        onTriggered: root.applyNow()
    }

    function currentKbOptions() {
        const value = root.hyprValues["input:kb_options"]

        return typeof value === "string" ? value : ""
    }

    function applyNow() {
        if (!root.ready || root.configDirectory === "")
            return

        if (root.step !== null) {
            // Something is running: try again when it is done.
            applyTimer.restart()
            return
        }

        if (root.reloadPending) {
            root.reloadPending = false
            root.phase = "reloading"
            root.queue = [{ command: ["hyprctl", "reload"], label: "reload" }]
            root.runNext()
            return
        }

        root.writeAndEval()
    }

    // The options that were last sent. A change made from outside this
    // manager (Reset to defaults, an imported settings file) is noticed by
    // comparing with it: an option that disappeared needs a reload.
    property var appliedValues: ({})

    onOptionsTextChanged: {
        if (!root.ready)
            return

        // Read the new text itself: `values` may not have been re-evaluated yet.
        const now = InputSettings.parse(root.optionsText)

        const gone = Object.keys(root.appliedValues).some(
            key => !Object.prototype.hasOwnProperty.call(now, key))

        if (gone)
            root.reloadPending = true

        if (InputSettings.serialize(now) !== InputSettings.serialize(root.appliedValues))
            root.scheduleApply()
    }

    // Writes the Lua file and sends the same Lua to the running Hyprland.
    function writeAndEval() {
        root.appliedValues = InputSettings.parse(root.optionsText)

        const kb = root.currentKbOptions()
        const lua = InputSettings.configLua(root.values, kb)

        luaFile.setText(InputSettings.fileText(root.values, kb))

        if (lua === "") {
            root.report("Saved.", false)
            return
        }

        root.queue = [{ command: ["hyprctl", "eval", lua], label: "eval" }]
        root.runNext()
    }

    function runNext() {
        if (root.queue.length === 0 && root.phase === "reloading") {
            // Hyprland has reloaded: read what it holds now before building the Lua.
            root.phase = "reading"
            root.step = { label: "read" }
            root.busy = true
            root.startReader(true)
            watchdog.restart()
            return
        }

        if (root.queue.length === 0) {
            root.step = null
            root.busy = false
            root.report("Applied.", false)
            root.refresh()
            return
        }

        const next = root.queue[0]

        root.queue = root.queue.slice(1)
        root.step = next
        root.busy = true

        runner.command = next.command
        runner.running = true
        watchdog.restart()
    }

    function stepFailed(message) {
        root.queue = []
        root.step = null
        root.busy = false
        root.phase = ""
        watchdog.stop()
        root.report(message
            + " The choice is saved. It needs Hyprland 0.55+ with a Lua config. Press the button again once Hyprland answers.", true)
    }

    function report(text, isError) {
        root.status = text
        root.statusIsError = isError
    }

    Process {
        id: runner

        stdout: StdioCollector {
            id: runnerOutput
        }

        stderr: StdioCollector {
            id: runnerError
        }

        onExited: (exitCode, exitStatus) => {
            watchdog.stop()

            if (root.step === null)
                return

            const output = String(runnerOutput.text).trim()

            // A failed eval can still exit 0: the reply decides.
            if (exitCode !== 0 || output.indexOf("ok") !== 0) {
                root.stepFailed(
                    "Hyprland did not accept the change"
                    + (output !== "" ? " (" + output.slice(0, 80) + ")." : ".")
                )
                return
            }

            root.runNext()
        }
    }

    Timer {
        id: watchdog

        interval: root.commandTimeoutMs
        repeat: false

        onTriggered: {
            if (root.step === null)
                return

            // Give up first, then stop the programs (their exit is then ignored).
            root.stepFailed("Hyprland did not answer in time.")
            runner.running = false
            reader.running = false
        }
    }

    FileView {
        id: luaFile

        path: root.luaFilePath

        atomicWrites: true
    }

    // =================================
    // READING HYPRLAND
    // =================================

    readonly property var optionNames: InputSettings.hyprNames()

    function refresh() {
        root.startReader(false)
    }

    // `fresh` marks a read that was started after a reload; one that was
    // already running (started before it) is read again.
    property bool readerFresh: false

    function startReader(fresh) {
        if (!root.ready || reader.running)
            return

        root.readerFresh = fresh

        reader.command = [
            "sh",
            "-c",
            "for o in \"$@\"; do hyprctl -j getoption \"$o\" 2>/dev/null | tr -d '\\n'; echo; done",
            "dynoshell"
        ].concat(root.optionNames)

        reader.running = true
    }

    Process {
        id: reader

        stdout: StdioCollector {
            id: readerOutput
        }

        onExited: (exitCode, exitStatus) => {
            if (root.phase === "reading" && !root.readerFresh) {
                root.startReader(true)
                return
            }

            root.hyprValues = InputSettings.parseSnapshot(readerOutput.text, root.optionNames)

            if (root.phase === "reading") {
                watchdog.stop()
                root.phase = ""
                root.step = null
                root.busy = false
                root.writeAndEval()
            }
        }
    }

    onReadyChanged: {
        if (!root.ready)
            return

        root.refresh()

        // Make the file exist and apply what is stored (after an update).
        if (root.changedCount > 0)
            root.scheduleApply()
    }

    // Hyprland discards run-time options when its config is reloaded.
    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (!root.ready || event.name !== "configreloaded")
                return

            root.refresh()

            if (root.changedCount > 0 && root.step === null)
                root.scheduleApply()
        }
    }
}
