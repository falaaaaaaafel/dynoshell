import QtQuick
import Quickshell.Io
import "../data/ClipboardItems.js" as ClipboardItems

// Reads which files an entry of the clipboard history stands for, and whether
// they are still there. null: the entry itself is gone.
Item {
    id: root

    signal done(var files)

    property var uris: []
    readonly property bool busy: entryReader.running || looker.running

    function read(id) {
        entryReader.command = ClipboardItems.readEntry(id)
        entryReader.running = true
    }

    Command {
        id: entryReader

        stdout: StdioCollector { id: entryText }

        onExited: (exitCode, exitStatus) => {
            root.uris = exitCode === 0 ? ClipboardItems.parseUris(entryText.text) : []

            if (root.uris.length === 0) {
                Qt.callLater(root.done, null)
                return
            }

            looker.command = ClipboardItems.lookAtFiles(root.uris)
            looker.running = true
        }
    }

    Command {
        id: looker

        stdout: StdioCollector { id: found }

        onExited: (exitCode, exitStatus) => {
            const files = ClipboardItems.parseFiles(root.uris, found.text)
            Qt.callLater(root.done, files)
        }
    }
}
