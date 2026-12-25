import QtQuick
import Quickshell.Io
import "../data/HyprGlass.js" as HyprGlass

// HyprGlass in the running Hyprland (Settings > Liquid Glass; R79): whether the
// plugin is there, and loading it. What the glass looks like is sent by
// InputOptionsManager.qml, with the rest of the look of windows.
//
// Loading a plugin makes Hyprland read its whole config again. So it happens at a
// login, when nobody notices, or when a person presses the button, and never
// because a switch was flipped. Nothing is polled: plugins/hyprglass/hyprglass.sh
// is asked at the start, when the glass is turned on, and when the page opens.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    property bool ready: true

    // Liquid glass is on, and not with Hyprland's own glass.
    property bool wanted: false

    // "" until the first answer. Then "waiting" (it can be loaded), "missing",
    // "loading", "on" (in Hyprland) or "problem".
    property string phase: ""
    property string problem: ""
    // DynoShell loaded it, not the person's own config.
    property bool ours: false

    readonly property bool busy: root.phase === "loading"

    // For InputOptionsManager: "on" while the plugin draws the glass (or is about
    // to), "idle" while it has to be told to do nothing, "" when there is nothing
    // to tell it, and "?" until that is known.
    readonly property string role: root.wanted ? (root.phase === "" ? "?" : root.phase === "on" || root.phase === "loading" ? "on" : "")
        : root.phase === "on" && root.ours ? "idle" : ""

    readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("../../plugins/hyprglass/hyprglass.sh")).replace(/^file:\/\//, ""))

    // A person asked for it: also after a crash.
    function load() {
        if (root.ready && root.wanted && !root.busy && root.phase !== "on")
            root.ask("up")
    }

    // Only looks: installed or updated in the meantime, say.
    function look() {
        if (root.ready && !root.busy)
            root.ask("look")
    }

    function ask(how) {
        if (how === "up")
            root.phase = "loading"
        root.problem = ""
        runner.next = ["sh", root.script, how]

        // The script stays a while after it loaded the plugin, and must: see
        // plugins/guard.sh. A look can wait for it, and tells nothing new.
        if (runner.running && how !== "look")
            runner.running = false
        else if (runner.running)
            runner.next = null
        else
            runner.begin()
    }

    onReadyChanged: root.start()
    Component.onCompleted: root.start()

    property bool started: false

    function start() {
        if (!root.ready || root.started)
            return

        root.started = true
        root.ask(root.wanted ? "login" : "look")
    }

    onWantedChanged: {
        // In Hyprland already: it draws at once.
        if (root.started && root.wanted && root.phase !== "on")
            root.look()
    }

    Command {
        id: runner

        // The command to start when the one before has ended, or null.
        property var next: null

        function begin() {
            runner.command = runner.next
            runner.next = null
            runner.running = true
        }

        stdout: SplitParser {
            onRead: line => {
                const next = runner.next === null ? HyprGlass.progress(line) : null

                if (next === null)
                    return

                root.ours = next.ours
                root.problem = next.problem
                root.phase = next.phase
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (runner.next !== null)
                runner.begin()
            else if (root.busy || root.phase === "")
                root.fail()
        }
    }

    // It ended without a word.
    function fail() {
        root.problem = HyprGlass.progress("problem load").problem
        root.phase = "problem"
    }
}
