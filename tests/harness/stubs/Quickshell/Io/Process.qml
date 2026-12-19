import QtQuick

// Stub of Quickshell.Io Process: runs nothing, asks FakeSystem what a command
// would do. Only what the services under test use is implemented.
QtObject {
    id: root

    property var command: []
    property bool running: false
    property var environment: ({})
    property var stdout: null
    property var stderr: null
    property bool stdinEnabled: false
    property string written: ""      // what was sent to standard input

    function write(text) { written += text }

    signal exited(int exitCode, int exitStatus)

    function signal(number) { FakeSystem.stop(root) }
    function startDetached() { FakeSystem.log.push("detached:" + command.join(" ")) }

    onRunningChanged: {
        if (running) {
            written = ""
            FakeSystem.start(root)
        }
        else
            FakeSystem.stop(root)
    }
}
