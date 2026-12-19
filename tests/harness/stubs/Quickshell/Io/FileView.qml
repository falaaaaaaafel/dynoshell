import QtQuick

// Stub of Quickshell.Io FileView: setText records the text in FakeSystem.
QtObject {
    property string path: ""
    property bool atomicWrites: false

    function setText(text) {
        const next = Object.assign({}, FakeSystem.files)
        next[path] = String(text)
        FakeSystem.files = next
        FakeSystem.fileWrites++
    }
}
