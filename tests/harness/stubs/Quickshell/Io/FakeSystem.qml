pragma Singleton
import QtQuick

// Fake operating system for service tests: records every command and models
// Mako's Do Not Disturb mode and a long-running idle inhibitor.
QtObject {
    id: root

    property var log: []
    property bool dndOn: false
    property var longRunning: []

    function reset() { log = []; dndOn = false; longRunning = [] }

    function finish(proc, code, stdoutText) {
        Qt.callLater(() => {
            if (stdoutText !== undefined && proc.stdout)
                proc.stdout.text = stdoutText
            proc.running = false
            proc.exited(code, 0)
        })
    }

    function start(proc) {
        const cmd = proc.command || []
        log.push(cmd.join(" "))

        if (cmd[0] === "makoctl" && cmd[1] === "mode" && cmd.length === 2) {
            finish(proc, 0, dndOn ? "default\ndo-not-disturb\n" : "default\n")
        } else if (cmd[0] === "makoctl" && cmd[1] === "mode" && cmd[2] === "-t") {
            dndOn = !dndOn
            finish(proc, 0)
        } else if (cmd[0] === "systemd-inhibit") {
            longRunning.push(proc)       // stays "running" until stopped
        } else {
            finish(proc, 0, "")
        }
    }

    function stop(proc) {
        const index = longRunning.indexOf(proc)
        if (index < 0)
            return
        longRunning.splice(index, 1)
        Qt.callLater(() => proc.exited(0, 0))
    }
}
