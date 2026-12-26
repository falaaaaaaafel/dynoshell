import QtQuick
import Quickshell
import Quickshell.Io
import "../data/ClipboardItems.js" as ClipboardItems
import "../data/HyprEval.js" as HyprEval

// Puts an entry of the clipboard history (or an emoji) on the clipboard and
// pastes it into the window that was active, and reads what the rows show of
// pictures and files while the popup is open.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // The InputManager: its list, and refreshClipboard().
    required property var manager

    // Settings > Control Centre > Paste right away.
    property bool pasteEnabled: true
    // The terminal chosen in Settings, one more to paste into as a terminal.
    property string terminal: ""

    readonly property string homeDirectory: Quickshell.env("HOME") || ""

    // The popup has to close: the paste follows as soon as it gave the keyboard back.
    signal pasteStarting()

    // Said in the popup for a moment.
    property string notice: ""
    property bool noticeIsError: false

    function say(text, isError) {
        root.notice = text
        root.noticeIsError = isError
        noticeEnd.restart()
    }

    Timer {
        id: noticeEnd
        interval: 3000
        onTriggered: root.notice = ""
    }

    // =================================
    // COPY AND PASTE
    // =================================

    // { entry | text, copyOnly, to, files, again }
    property var job: null
    readonly property bool busy: root.job !== null

    function pick(entry, copyOnly) {
        return entry ? root.begin({ entry: entry, copyOnly: copyOnly }) : false
    }

    function pickText(text, copyOnly) {
        return root.begin({ text: String(text), copyOnly: copyOnly })
    }

    function begin(job) {
        if (root.busy || pasteDelay.running || paster.running)
            return false

        root.job = job
        root.notice = ""

        if (root.pasteEnabled && !job.copyOnly)
            windowQuery.running = true
        else
            root.copy()

        return true
    }

    function copy() {
        const job = root.job

        if (job.entry && job.entry.kind === "files") {
            jobFiles.read(job.entry.id)
            return
        }

        copier.command = job.entry ? ClipboardItems.copyEntry(job.entry) : ClipboardItems.copyText(job.text)
        copier.running = true
    }

    function copyFiles(files) {
        const there = files.filter(file => file.there)

        if (there.length === 0) {
            root.fail("Not found: it was moved or deleted")
            return
        }

        copier.command = root.job.to && root.job.to.terminal
            ? ClipboardItems.copyPaths(there) : ClipboardItems.copyFiles(there)
        copier.running = true
    }

    // The entry has another id since the list was read: once more with the new list.
    function gone() {
        if (root.job.again || !root.job.entry) {
            root.fail("This item is no longer in the history")
            return
        }

        root.job = Object.assign({}, root.job, { again: true })
        root.manager.refreshClipboard()
    }

    Connections {
        target: root.manager

        function onClipboardListed() {
            if (!root.job || !root.job.again || copier.running || jobFiles.busy)
                return

            const entry = ClipboardItems.successor(root.manager.clipboardItems, root.job.entry)

            if (!entry) {
                root.fail("This item is no longer in the history")
                return
            }

            root.job = Object.assign({}, root.job, { entry: entry })
            root.copy()
        }
    }

    function fail(text) {
        root.job = null
        root.say(text, true)
    }

    Command {
        id: windowQuery

        command: ["hyprctl", "activewindow", "-j"]

        stdout: StdioCollector { id: windowAnswer }

        onExited: (exitCode, exitStatus) => {
            if (!root.job)
                return

            root.job.to = exitCode === 0 ? ClipboardItems.target(windowAnswer.text, root.terminal) : null
            root.copy()
        }
    }

    ClipboardFiles {
        id: jobFiles

        onDone: files => {
            if (!root.job)
                return
            if (files === null)
                root.gone()
            else
                root.copyFiles(files)
        }
    }

    Command {
        id: copier

        onExited: (exitCode, exitStatus) => {
            const job = root.job

            if (!job)
                return

            if (exitCode === 3) {
                root.gone()
                return
            }

            if (exitCode !== 0) {
                if (exitCode === 127) {
                    root.fail("Copying needs the wl-clipboard package")
                } else {
                    console.warn("[Input] Copying to the clipboard failed:", exitCode)
                    root.fail("Copying failed")
                }
                return
            }

            root.job = null

            if (!job.to) {
                root.say("Copied", false)
                return
            }

            paster.command = HyprEval.command(ClipboardItems.pasteLua(job.to, job.entry ? job.entry.kind : "text"))
            root.pasteStarting()
            pasteDelay.restart()
        }
    }

    // The keyboard goes back to the window with the frame after the popup closed.
    Timer {
        id: pasteDelay
        interval: 150
        onTriggered: paster.running = true
    }

    Command {
        id: paster

        stdout: StdioCollector { id: pasteAnswer }

        onExited: (exitCode, exitStatus) => {
            const answer = pasteAnswer.text.trim()

            if (exitCode !== 0 || (answer !== "" && answer !== "ok"))
                console.warn("[Input] Pasting failed, it is on the clipboard:", exitCode, answer)
        }
    }

    // =================================
    // WHAT THE ROWS SHOW
    // =================================

    // By id: { picture: path } or { files: [...] }.
    property var details: ({})
    property var wanted: []
    property var reading: null
    property bool open: false

    function show() {
        root.details = {}
        root.notice = ""
        root.open = true
    }

    function hide() {
        if (!root.open)
            return

        root.open = false
        root.wanted = []
        root.reading = null
        pictureReader.running = false
        pictureDrop.running = true
    }

    function want(entry) {
        if (!root.open || !entry || (entry.kind !== "image" && entry.kind !== "files") || root.details[entry.id]
                || (root.reading && root.reading.id === entry.id) || root.wanted.some(other => other.id === entry.id))
            return

        root.wanted = root.wanted.concat([entry])
        root.readNext()
    }

    function unwant(id) {
        root.wanted = root.wanted.filter(entry => entry.id !== id)
    }

    function readNext() {
        if (root.reading || root.wanted.length === 0 || pictureReader.running || pictureDrop.running || rowFiles.busy)
            return

        root.reading = root.wanted[0]
        root.wanted = root.wanted.slice(1)

        if (root.reading.kind === "files") {
            rowFiles.read(root.reading.id)
        } else {
            pictureReader.command = ClipboardItems.pictureFile(root.reading.id)
            pictureReader.running = true
        }
    }

    function learned(detail) {
        if (root.reading) {
            root.details = Object.assign({}, root.details, { [root.reading.id]: detail })
            root.reading = null
        }

        Qt.callLater(root.readNext)
    }

    ClipboardFiles {
        id: rowFiles
        onDone: files => root.learned({ files: files || [] })
    }

    Command {
        id: pictureReader

        stdout: StdioCollector { id: pictureAnswer }

        onExited: (exitCode, exitStatus) => root.learned({ picture: exitCode === 0 ? pictureAnswer.text : "" })
    }

    Command {
        id: pictureDrop
        command: ClipboardItems.dropPictures()
        onExited: (exitCode, exitStatus) => root.readNext()
    }
}
