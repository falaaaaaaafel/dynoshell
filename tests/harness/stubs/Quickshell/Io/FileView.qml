import QtQuick

// Stub of Quickshell.Io FileView: setText records the text in FakeSystem.
// Reading: a path that FakeSystem.files holds "loads" (loaded), any other
// path fails to load (loadFailed), one event loop turn after the path is set.
QtObject {
    id: root

    property string path: ""
    property bool atomicWrites: false
    property bool printErrors: true

    signal loaded()
    signal loadFailed(int error)

    function text() {
        return Object.prototype.hasOwnProperty.call(FakeSystem.files, path) ? FakeSystem.files[path] : ""
    }

    function setText(text) {
        const next = Object.assign({}, FakeSystem.files)
        next[path] = String(text)
        FakeSystem.files = next
        FakeSystem.fileWrites++
    }

    function reload() {
        const wanted = path
        if (wanted === "")
            return
        Qt.callLater(() => {
            if (root.path !== wanted)
                return
            if (Object.prototype.hasOwnProperty.call(FakeSystem.files, wanted))
                root.loaded()
            else
                root.loadFailed(1)
        })
    }

    onPathChanged: {
        if (path === "")
            return
        const wanted = path
        Qt.callLater(() => {
            if (root.path !== wanted)
                return
            if (Object.prototype.hasOwnProperty.call(FakeSystem.files, wanted))
                root.loaded()
            else
                root.loadFailed(1)
        })
    }
}
