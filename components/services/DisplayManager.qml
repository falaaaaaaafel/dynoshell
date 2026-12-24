import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import "../data/Displays.js" as Displays
import "../data/HyprEval.js" as HyprEval

// Monitors for Settings > Display: resolution, refresh rate, scale, rotation,
// position, variable refresh rate, 10-bit colour, mirroring and on/off.
//
//   * Only what a person changed is stored, per output, as JSON text (a
//     preference, `rulesText`).
//   * A change is applied to the running Hyprland with `hyprctl eval
//     'hl.monitor({...})'` (Lua config, 0.55+) and written to
//     <config>/monitors.lua, which hyprland.lua can load. Nothing in the
//     user's own Hyprland config is modified.
//   * A change that can leave a screen unreadable (mode, scale, rotation,
//     mirroring, switching a display off) asks "Keep these settings?" and goes
//     back by itself after `confirmSeconds`.
//   * The monitors are read with `hyprctl -j monitors all` when the page opens,
//     after a change and on Hyprland's monitor events while the page is open.
//     Nothing is polled.
//   * A Hyprland config reload discards run-time rules; the `configreloaded`
//     event makes the manager apply the stored ones again (also when the page
//     is closed, so the choices hold while DynoShell runs).
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // True while Settings > Display is open.
    property bool monitoring: false

    // JSON text of the changed displays (bound to a preference in shell.qml).
    property string rulesText: "{}"
    property string configDirectory: ""
    // True once the config directory exists.
    property bool ready: false

    property int confirmSeconds: 15
    property int commandTimeoutMs: 6000

    signal rulesEdited(string text)

    readonly property string luaFilePath: root.configDirectory + "/monitors.lua"
    readonly property var rules: Displays.parseRules(root.rulesText)
    readonly property int changedCount: Object.keys(root.rules).length

    // [{ name, description, width, height, refresh, x, y, scale, ... }] (Displays.parseMonitors).
    property var monitors: []
    property bool loaded: false
    property bool available: false
    property string problem: ""

    property string status: ""
    property bool statusIsError: false
    readonly property bool busy: runner.running || root.queue.length > 0

    // "Keep these settings?": { output, previousText, next, revertLua } and the seconds left.
    property var confirm: null
    property int secondsLeft: 0

    // Commands still to run: [{ command, label }].
    property var queue: []
    property string doneMessage: ""

    // =================================
    // ACTIONS
    // =================================

    function refresh() {
        if (reader.running) {
            root.readAgain = true
            return
        }
        reader.running = true
    }

    property bool readAgain: false

    function monitor(name) {
        return root.monitors.find(m => m.name === name) || null
    }

    // Resolution "2560x1440" and refresh rate "143.97".
    function setMode(output, resolution, rate) {
        const mode = rate !== "" ? resolution + "@" + rate : resolution
        return root.change(output, { mode: mode }, true)
    }

    function setScale(output, scale) {
        return root.change(output, { scale: Number(scale) }, true)
    }

    function setRotation(output, transform) {
        return root.change(output, { transform: Number(transform) }, true)
    }

    function setPosition(output, x, y) {
        return root.change(output, { position: Math.round(x) + "x" + Math.round(y) }, false)
    }

    function setVrr(output, on) {
        return root.change(output, { vrr: on ? 1 : 0 }, false)
    }

    function setTenBit(output, on) {
        return root.change(output, { bitdepth: on ? 10 : 8 }, true)
    }

    // "" stops mirroring.
    function setMirror(output, target) {
        if (target === output)
            return false
        return root.change(output, { mirror: target }, true)
    }

    function setEnabled(output, on) {
        if (!on && !Displays.canDisable(root.monitors, output)) {
            root.report("The last display that is on cannot be switched off.", true)
            return false
        }
        return root.change(output, { disabled: on ? null : true }, true)
    }

    // Forgets what was changed for this display: Hyprland reloads its own
    // config, then the other stored displays are applied again.
    function resetDisplay(output) {
        if (root.rules[output] === undefined || root.busy)
            return false

        const next = Displays.withChange(root.rules, output, { mode: null, position: null, scale: null, transform: null, vrr: null, bitdepth: null, mirror: null, disabled: null })
        root.keep()
        root.store(next)
        root.run([{ command: ["hyprctl", "reload"], label: "reload" }], "Back to your Hyprland settings.")
        return true
    }

    function change(output, changes, risky) {
        const before = root.monitor(output)

        if (before === null || root.busy)
            return false

        // A new change keeps the one waiting for an answer.
        if (root.confirm !== null)
            root.keep()

        const previousText = Displays.serializeRules(root.rules)
        const next = Displays.withChange(root.rules, output, changes)
        const lua = Displays.monitorLua(Displays.fullRule(before, next[output] || {}))

        // A risky change is only tried until it is kept: it is saved (settings
        // and monitors.lua) by keep(), so a crash or a hard reset during the
        // countdown comes back with the last settings that were confirmed.
        if (risky) {
            root.confirm = { output: output, previousText: previousText, next: next, revertLua: Displays.monitorLua(Displays.revertRule(before)) }
            root.secondsLeft = root.confirmSeconds
            countdown.restart()
        } else {
            root.store(next)
        }

        root.run([{ command: HyprEval.command(lua), label: "eval" }], risky ? "" : "Applied.")
        return true
    }

    function keep() {
        if (root.confirm === null)
            return
        const next = root.confirm.next
        root.confirm = null
        countdown.stop()
        root.store(next)
        root.report("Kept.", false)
    }

    function revert() {
        const c = root.confirm

        if (c === null)
            return

        root.confirm = null
        countdown.stop()
        // Nothing was saved while it waited; only Hyprland needs the old mode back.
        root.queue = []
        root.run([{ command: HyprEval.command(c.revertLua), label: "eval" }], "The previous settings are back.")
    }

    // Applies every stored rule (after start, an update or a config reload).
    function applyAll() {
        if (!root.ready || root.changedCount === 0)
            return

        const lua = Displays.configLua(root.rules, root.monitors)
        luaFile.setText(Displays.fileText(root.rules, root.monitors, root.luaFilePath))
        root.run([{ command: HyprEval.command(lua), label: "eval" }], "")
    }

    // The rules text this manager last stored (or found at start). A
    // different text arriving through `rulesText` came from outside: a
    // settings reset, an import or a profile.
    property string ownText: ""

    function store(next) {
        const text = Displays.serializeRules(next)

        root.ownText = text

        if (text !== Displays.serializeRules(root.rules))
            root.rulesEdited(text)

        if (root.ready)
            luaFile.setText(Displays.fileText(next, root.monitors, root.luaFilePath))
    }

    function run(steps, message) {
        root.queue = root.queue.concat(steps)
        root.doneMessage = message
        root.runNext()
    }

    function runNext() {
        if (runner.running)
            return

        if (root.queue.length === 0) {
            if (root.doneMessage !== "")
                root.report(root.doneMessage, false)
            // What Hyprland holds now (only while the page shows it).
            if (root.monitoring)
                root.refresh()
            return
        }

        const next = root.queue[0]
        root.queue = root.queue.slice(1)
        runner.label = next.label
        runner.command = next.command
        runner.running = true
        watchdog.restart()
    }

    function failed(message) {
        root.queue = []
        watchdog.stop()
        root.report(message + " It needs Hyprland 0.55+ with a Lua config.", true)
        if (root.monitoring)
            root.refresh()
    }

    function report(text, isError) {
        root.status = text
        root.statusIsError = isError
    }

    // =================================
    // PROCESSES
    // =================================

    Process {
        id: reader

        command: ["hyprctl", "-j", "monitors", "all"]

        stdout: StdioCollector { id: readerOutput }
        stderr: StdioCollector { id: readerErrors }

        onExited: (exitCode, exitStatus) => {
            root.loaded = true

            if (exitCode !== 0) {
                root.available = false
                root.problem = exitCode === 127
                    ? "hyprctl was not found. Display settings need Hyprland."
                    : "Hyprland did not answer" + (String(readerErrors.text || "").trim() !== "" ? ": " + String(readerErrors.text).trim().split("\n")[0] : ".")
            } else {
                root.monitors = Displays.parseMonitors(String(readerOutput.text || ""))
                root.available = root.monitors.length > 0
                root.problem = root.available ? "" : "Hyprland reported no display."
            }

            if (root.readAgain) {
                root.readAgain = false
                Qt.callLater(root.refresh)
            }
        }
    }

    Process {
        id: runner

        property string label: ""

        stdout: StdioCollector { id: runnerOutput }

        onExited: (exitCode, exitStatus) => {
            watchdog.stop()

            const output = String(runnerOutput.text || "").trim()

            // A failed eval can still exit 0: the reply decides.
            if (exitCode !== 0 || (runner.label === "eval" && output.indexOf("ok") !== 0)) {
                root.failed("Hyprland did not accept the change" + (output !== "" ? " (" + output.slice(0, 80) + ")." : "."))
                return
            }

            Qt.callLater(root.runNext)
        }
    }

    Timer {
        id: watchdog

        interval: root.commandTimeoutMs

        onTriggered: {
            root.failed("Hyprland did not answer in time.")
            runner.running = false
        }
    }

    // Runs only while "Keep these settings?" waits.
    Timer {
        id: countdown

        interval: 1000
        repeat: true

        onTriggered: {
            root.secondsLeft -= 1
            if (root.secondsLeft <= 0)
                root.revert()
        }
    }

    FileView {
        id: luaFile

        path: root.luaFilePath
        atomicWrites: true
    }

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            const name = String(event.name)

            if (name === "configreloaded") {
                root.applyAll()
                if (root.monitoring)
                    root.refresh()
            } else if (root.monitoring && /^monitor(added|removed)/.test(name)) {
                root.refresh()
            }
        }
    }

    // Closing the page does not stop "Keep these settings?": if the screen
    // cannot be read, the old settings still come back.
    onMonitoringChanged: {
        if (root.monitoring)
            root.refresh()
    }

    // The stored choices are applied once at start (they hold while DynoShell
    // runs; monitors.lua keeps them without it). Read the displays first so
    // the rules are complete.
    // A reset or import changed the stored displays: monitors.lua is written
    // again and Hyprland reloads its own config, after which (configreloaded)
    // the displays still stored are applied again. Without this the old
    // modes stayed in monitors.lua and came back at every start (R53).
    onRulesTextChanged: {
        if (!root.ready)
            return

        // Parsed here: the `rules` binding may not be updated yet.
        const next = Displays.parseRules(root.rulesText)
        const text = Displays.serializeRules(next)

        if (text === root.ownText)
            return

        root.ownText = text

        if (root.confirm !== null) {
            root.confirm = null
            countdown.stop()
        }

        luaFile.setText(Displays.fileText(next, root.monitors, root.luaFilePath))
        root.run([{ command: ["hyprctl", "reload"], label: "reload" }], "")
    }

    onReadyChanged: {
        if (root.ready)
            root.ownText = Displays.serializeRules(root.rules)

        if (root.ready && root.changedCount > 0) {
            startRead.running = true
        }
    }

    Process {
        id: startRead

        command: ["hyprctl", "-j", "monitors", "all"]

        stdout: StdioCollector { id: startOutput }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0)
                root.monitors = Displays.parseMonitors(String(startOutput.text || ""))
            root.applyAll()
        }
    }
}
