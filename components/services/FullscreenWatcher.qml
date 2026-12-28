import QtQuick
import Quickshell.Hyprland
import Quickshell.Io

// Whether the window in front is full screen: sounds stay quiet and an update
// waits while it is.
//
// Hyprland's `fullscreen` event only tells of a change to a window's own
// state. Focus moving to another window, workspace or monitor and the
// full-screen window closing are asked about, once for a burst of events.
QtObject {
    id: root

    property bool fullscreen: false

    // Workspace -> 1 for a maximised window, 2 for one that fills the screen
    // and covers the bar. Only what was seen; replaced as a whole.
    property var modes: ({})

    function remember(workspace, mode) {
        if ((root.modes[workspace] || 0) === mode)
            return

        const next = Object.assign({}, root.modes)
        next[workspace] = mode
        root.modes = next
    }
    // Tests settle faster.
    property int settleMs: 80

    readonly property var changes: ["workspace", "workspacev2", "activewindowv2", "focusedmon", "focusedmonv2", "closewindow",
                                    "activespecial", "activespecialv2"]
    property bool askAgain: false

    function look() {
        if (root.query.running)
            root.askAgain = true
        else
            root.query.running = true
    }

    Component.onCompleted: root.look()

    readonly property var events: Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (!event)
                return
            if (event.name === "fullscreen") {
                root.fullscreen = String(event.data) !== "0"
                if (!root.fullscreen && Hyprland.focusedWorkspace)
                    root.remember(Hyprland.focusedWorkspace.id, 0)
            }
            if (event.name === "fullscreen" || root.changes.indexOf(event.name) >= 0)
                root.settle.restart()
        }
    }

    readonly property var settle: Timer {
        interval: root.settleMs
        onTriggered: root.look()
    }

    readonly property var query: Command {
        command: ["hyprctl", "-j", "activewindow"]
        stdout: StdioCollector { id: windowOutput }

        onExited: exitCode => {
            if (root.askAgain) {
                root.askAgain = false
                Qt.callLater(root.look)
                return
            }

            let full = false

            try {
                const active = exitCode === 0 ? JSON.parse(windowOutput.text || "{}") : {}
                const mode = Number(active.fullscreen || 0)

                full = mode > 0
                if (full && active.workspace)
                    root.remember(active.workspace.id, mode === 1 ? 1 : 2)
            } catch (e) {
                full = false
            }

            root.fullscreen = full
        }
    }
}
