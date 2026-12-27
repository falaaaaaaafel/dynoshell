import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import "../data/Capture.js" as Capture
import "../data/WindowActions.js" as WindowActions

// The screenshot and recording bar: what is chosen, what is on the screens, the
// timer, and the file that comes out with what can be done with it. The rules
// and the commands are in Capture.js; QuickToggleManager runs the recorder.
//
//   ""  ->  "looking"    pictures of the screens and the list of windows
//       ->  "choosing"   the bar and the selection are shown
//       ->  "counting"   the timer
//       ->  "taking"     the photo is being saved
//
// Nothing here runs while the bar is closed.
Item {
    id: root

    width: 0
    height: 0
    visible: false

    // QuickToggleManager, CapabilityManager.
    required property var recorder
    required property var capabilities
    // LockBackdropCapture and CapturePictures, in a window that is shown.
    required property var stills
    required property var pictures

    property string scriptPath: ""
    property bool ready: false
    property bool locked: false

    // The stored options, as text.
    property string optionsText: "{}"
    signal optionsEdited(string text)
    readonly property var options: Capture.parseOptions(root.optionsText)

    // The pictures are taken: popups may close, the bar comes.
    signal opening()

    property string phase: ""
    readonly property bool busy: root.phase !== ""
    readonly property bool choosing: root.phase === "choosing"
    onLockedChanged: if (root.locked) root.close()

    // "photo-area" and so on.
    property string modeId: "photo-area"
    readonly property var mode: Capture.mode(root.modeId)
    // Opened for one thing (Super+Shift+4): no bar, only the selection.
    property bool quick: false
    property bool copyOnly: false

    // The screen with the bar, and the one with the selection (their names).
    property string barScreen: ""
    property string areaScreen: ""
    property var area: null

    // Screen name -> its windows, the topmost first.
    property var windows: ({})
    property var pointed: null

    readonly property bool hasGsr: root.capabilities.has("gpu-screen-recorder")
    readonly property bool recording: root.recorder.recordingActive
    readonly property bool pointerOption: root.mode.kind === "video" ? root.options.videoCursor : root.options.photoCursor

    function set(changes) {
        root.optionsEdited(Capture.withOptions(root.optionsText, changes))
    }

    function screenNamed(name) {
        return Quickshell.screens.filter(s => s.name === name)[0] || Quickshell.screens[0] || null
    }

    function boundsOf(name) {
        const screen = root.screenNamed(name)
        return { width: screen ? screen.width : 0, height: screen ? screen.height : 0 }
    }

    // What can be recorded only with gpu-screen-recorder is said in the bar.
    readonly property string hint: {
        if (root.mode.kind !== "video" || root.hasGsr)
            return ""

        const missing = Capture.missingWithoutGsr({ what: root.mode.what, cursor: root.options.videoCursor, mic: root.options.mic, system: root.options.system })

        return missing.length === 0 ? "" : "Without gpu-screen-recorder " + missing.join(", ")
    }

    // =================================
    // OPEN AND CLOSE
    // =================================

    // Asked for once more it closes, as the key that opened it does on a Mac.
    function open(modeId, quick, copyOnly) {
        if (!root.ready || root.locked || root.phase === "taking" || root.phase === "looking")
            return false

        if (root.busy) {
            root.close()
            return false
        }

        const wanted = modeId || (root.options.remember ? root.options.mode : "photo-area")

        root.modeId = Capture.mode(wanted).id
        // While something is recorded the bar opens with its Stop button.
        if (!modeId && root.recording)
            root.modeId = "video-" + root.mode.what
        root.quick = quick === true
        root.copyOnly = copyOnly === true
        root.pointed = null
        root.forgetFile()
        root.look()

        return true
    }

    function close() {
        lookEnd.stop()
        fadeEnd.stop()
        counter.stop()
        root.phase = ""
        root.afterLook = null
        root.pointed = null
        root.stills.cancel()
        root.stills.clear()
        root.pictures.clear()
    }

    function choose(modeId) {
        root.modeId = modeId
        root.pointed = null
        root.wantWindows()
    }

    // ---- what is on the screens

    property int looks: 0
    property var afterLook: null

    function look() {
        root.phase = "looking"
        root.looks = 2
        reader.running = true
        root.stills.paintCursor = root.options.photoCursor
        if (!root.stills.capture())
            root.looks--
        lookEnd.restart()
    }

    function looked() {
        if (root.phase !== "looking" || --root.looks > 0)
            return

        lookEnd.stop()

        if (root.afterLook !== null) {
            const next = root.afterLook
            root.afterLook = null
            root.phase = "taking"
            next()
            return
        }

        if (root.quick && root.mode.what === "screen") {
            root.areaScreen = root.barScreen
            root.phase = "choosing"
            root.take()
            return
        }

        root.startArea()
        root.opening()
        root.phase = "choosing"
        root.wantWindows()
    }

    Connections {
        target: root.stills
        function onFinished(complete) { root.looked() }
    }

    // A compositor that gives no picture: the bar comes without.
    Timer {
        id: lookEnd
        interval: 1500
        onTriggered: {
            console.warn("[Capture] The screens could not be copied in time")
            root.stills.cancel()
            root.looks = 1
            root.looked()
        }
    }

    Command {
        id: reader

        command: ["sh", "-c", "hyprctl -j monitors; echo @@dynoshell@@; hyprctl -j clients"]
        stdout: StdioCollector { id: answer }

        onExited: (exitCode, exitStatus) => {
            const parts = answer.text.split("@@dynoshell@@")
            const shown = Capture.shownWorkspaces(parts[0])
            const list = WindowActions.windows(parts[1] || "")
            const found = {}

            for (const screen of Quickshell.screens)
                found[screen.name] = shown[screen.name] ? Capture.windowsOn(list, screen, shown[screen.name]) : []

            root.windows = found

            const focused = Object.keys(shown).filter(name => shown[name].focused)[0]
            const first = root.screenNamed(focused)
            if (root.afterLook === null)
                root.barScreen = first ? first.name : ""

            root.looked()
        }
    }

    // The selection of last time, if its screen is there; else the bar starts
    // with the middle of the screen and Super+Shift+4 with none.
    function startArea() {
        const last = root.options.remember && !root.quick && Quickshell.screens.some(s => s.name === root.options.screen)
            ? Capture.fitted(root.options.area, root.boundsOf(root.options.screen)) : null

        root.areaScreen = last ? root.options.screen : root.barScreen
        root.area = last || (root.quick ? null : Capture.middle(root.boundsOf(root.barScreen)))
    }

    // A photo of a window is of the window alone, also where another one lies
    // over it. Its picture is taken when the choosing starts, like the screens'.
    function wantWindows() {
        if (root.choosing && root.modeId === "photo-window")
            root.pictures.want([].concat(...Object.values(root.windows)).map(w => w.address))
    }

    // =================================
    // TAKING IT
    // =================================

    function select(screenName, area) {
        root.areaScreen = screenName
        root.area = area
    }

    readonly property bool canTake: root.choosing && (root.mode.what === "window" ? root.pointed !== null
        : root.mode.what === "screen" || Capture.bigEnough(root.area))

    // What the button, Enter and a click do.
    function take() {
        if (root.recording && root.mode.kind === "video") {
            root.stop()
            return
        }

        if (!root.canTake)
            return

        const target = {
            kind: root.mode.kind,
            what: root.mode.what,
            screen: root.mode.what === "area" ? root.areaScreen : root.mode.what === "window" ? root.pointed.screen : root.areaScreen || root.barScreen,
            address: root.mode.what === "window" ? root.pointed.address : "",
            area: root.mode.what === "area" ? root.area : root.mode.what === "window" ? root.pointed : null,
            copyOnly: root.copyOnly
        }

        if (!root.quick)
            root.set(root.mode.what === "area" ? { mode: root.modeId, screen: root.areaScreen, area: root.area } : { mode: root.modeId })

        if (!root.quick && root.options.timer > 0) {
            root.count(target)
            return
        }

        root.go(target)
    }

    // ---- the timer

    property int counted: 0
    property var counting: null

    function count(target) {
        root.counting = target
        root.counted = root.options.timer
        root.phase = "counting"
        root.stills.clear()
        root.pictures.clear()
        counter.restart()
    }

    Timer {
        id: counter
        interval: 1000
        repeat: true
        onTriggered: {
            if (--root.counted > 0)
                return

            stop()

            if (root.counting.kind === "video") {
                root.go(root.counting)
                return
            }

            // The number is off the screen first, then a new picture is made.
            root.phase = "taking"
            fadeEnd.then = () => {
                root.afterLook = () => root.go(root.counting)
                root.look()
            }
            fadeEnd.restart()
        }
    }

    // Hyprland fades the bar out; a recording starts after that.
    Timer {
        id: fadeEnd
        property var then: null
        interval: 350
        onTriggered: {
            const next = then
            then = null
            if (next)
                next()
        }
    }

    function go(target) {
        root.phase = "taking"

        if (target.kind === "video") {
            fadeEnd.then = () => root.record(target)
            fadeEnd.restart()
            return
        }

        root.shooting = target
        pathMaker.command = Capture.photoPathCommand(root.options, target.copyOnly)
        pathMaker.running = true
    }

    // ---- a photo

    property var shooting: null

    Command {
        id: pathMaker

        stdout: StdioCollector { id: pathAnswer }

        onExited: (exitCode, exitStatus) => {
            const path = exitCode === 0 ? Capture.printedPath(pathAnswer.text) : ""

            // The screen was locked meanwhile.
            if (root.phase !== "taking")
                return

            if (path === "") {
                root.failed("The folder for screenshots cannot be written to.")
                return
            }

            const target = root.shooting
            const done = ok => {
                if (ok)
                    root.shot(path, target)
                else
                    root.failed(target.what === "window" ? "The window is gone, or it gave no picture." : "The screen gave no picture.")
            }

            if (target.what === "window")
                root.pictures.saveWindow(target.address, path, done)
            else
                root.pictures.saveScreen(root.stills.urlFor(target.screen), target.area, root.boundsOf(target.screen), path, done)
        }
    }

    function shot(path, target) {
        root.close()
        root.recorder.screenshotTaken()
        copier.command = Capture.copyCommand(path)
        copier.running = true
        root.show(path, target.screen, target.copyOnly || root.options.place === "clipboard")
    }

    Command {
        id: copier
        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.tell("Not copied", exitCode === 127 ? "Copying needs the wl-clipboard package." : "The clipboard did not take it.")
        }
    }

    function failed(why) {
        root.close()
        console.warn("[Capture]", why)
        root.tell("The screenshot did not work", why)
    }

    Command { id: teller }

    function tell(title, text) {
        if (teller.running)
            return
        teller.command = ["notify-send", "--app-name=DynoShell", "--icon=camera-photo", title, text]
        teller.running = true
    }

    // ---- a recording

    // The window that is being recorded; when it closes the recording ends.
    property string recordedWindow: ""
    property string recordedScreen: ""

    function record(target) {
        const job = {
            what: target.what, address: target.address, screen: target.screen,
            area: target.what === "window" ? Capture.onScreen(target.area, root.boundsOf(target.screen)) : target.area,
            cursor: root.options.videoCursor, mic: root.options.mic, system: root.options.system
        }
        const options = root.options
        const screen = root.screenNamed(target.screen)
        const gsr = Capture.recorderFor(job, root.hasGsr) === "gsr"

        root.close()

        const started = root.recorder.record({
            needsMic: job.mic && !gsr,
            stopSignal: gsr ? 15 : 2,
            command: source => gsr ? Capture.gsrCommand(options, job, root.scriptPath) : Capture.wfCommand(options, job, source, screen)
        })

        if (!started) {
            root.tell("Already recording", "Stop the other recording first.")
            return
        }

        root.recordedScreen = target.screen
        root.recordedWindow = gsr && job.what === "window" ? job.address : ""
    }

    // Super+Ctrl+Escape: the recording, or the timer before one.
    function stop() {
        if (root.busy)
            root.close()
        root.recorder.stopRecording()
    }

    Connections {
        target: Hyprland
        enabled: root.recordedWindow !== ""
        function onRawEvent(event) {
            if (event.name === "closewindow" && WindowActions.address(event.data) === root.recordedWindow)
                root.recorder.stopRecording()
        }
    }

    Connections {
        target: root.recorder

        function onRecordingActiveChanged() {
            if (!root.recorder.recordingActive)
                root.recordedWindow = ""
        }

        function onScreenshotSaved(path) { root.show(Capture.printedPath(path), "", false) }
        function onRecordingDone(path) {
            root.show(Capture.printedPath(path), root.recordedScreen, false)
            root.recordedScreen = ""
        }
    }

    // =================================
    // WHAT CAME OUT: THE THUMBNAIL
    // =================================

    // { path, video, picture, screen, temporary } or null.
    property var file: null
    property int frames: 0

    function show(path, screen, temporary) {
        root.forgetFile()

        if (path === "" || !root.options.thumbnail || root.locked)
            return

        root.file = { path: path, video: Capture.isVideo(path), picture: "", screen: screen || root.barScreen, temporary: temporary }

        if (!root.file.video) {
            root.file = Object.assign({}, root.file, { picture: Capture.uri(path) })
        } else {
            framer.name = "thumbnail-" + Date.now()
            framer.command = Capture.frameCommand(path, 0, 480, framer.name)
            framer.running = true
        }
    }

    Command {
        id: framer
        property string name: ""
        stdout: StdioCollector { id: frameAnswer }
        onExited: (exitCode, exitStatus) => {
            const picture = Capture.printedPath(frameAnswer.text)
            if (root.file !== null && root.file.video && picture !== "")
                root.file = Object.assign({}, root.file, { picture: Capture.uri(picture), frame: picture })
        }
    }

    function forgetFile() {
        const old = root.file
        root.file = null
        if (old !== null && old.frame)
            Quickshell.execDetached(Capture.deleteCommand(old.frame))
    }

    // "edit", "copy", "folder", "open", "delete".
    function act(what) {
        const file = root.file

        if (file === null)
            return

        root.forgetFile()

        if (what === "edit" && file.video && root.capabilities.has("ffmpeg"))
            root.trimPath = file.path
        else if (what === "edit" || what === "open")
            Quickshell.execDetached(file.video || what === "open" ? Capture.openCommand(file.path) : Capture.editCommand(file.path))
        else if (what === "folder")
            Quickshell.execDetached(Capture.folderCommand(file.path))
        else if (what === "delete")
            Quickshell.execDetached(Capture.deleteCommand(file.path))
        else if (what === "copy") {
            copier.command = Capture.copyCommand(file.path)
            copier.running = true
        }
    }

    // =================================
    // TRIMMING
    // =================================

    property string trimPath: ""
    property real trimLength: 0
    property bool trimming: false
    property string trimError: ""
    // Picture of the time that was asked for last, and the row of small ones.
    property string trimFrame: ""
    property var strip: []
    readonly property int stripCount: 8

    onTrimPathChanged: {
        const old = root.strip.concat(root.trimFrame !== "" ? [root.trimFrame] : [])
        if (old.length > 0)
            Quickshell.execDetached(["rm", "-f", "--"].concat(old))

        root.trimLength = 0
        root.trimError = ""
        root.trimFrame = ""
        root.strip = []
        root.trimAsked = -1
        if (root.trimPath !== "") {
            measurer.command = Capture.lengthCommand(root.trimPath)
            measurer.running = true
        }
    }

    Command {
        id: measurer
        stdout: StdioCollector { id: lengthAnswer }
        onExited: (exitCode, exitStatus) => {
            root.trimLength = Capture.seconds(lengthAnswer.text)
            if (root.trimLength === 0)
                root.trimError = "This recording cannot be read."
            else
                root.nextFrame()
        }
    }

    // One picture at a time: the one under the handle first, then the row.
    property real trimAsked: -1
    property int trimPictures: 0

    function askFrame(second) {
        root.trimAsked = second
        root.nextFrame()
    }

    function nextFrame() {
        if (trimmer.running || root.trimPath === "" || root.trimLength === 0)
            return

        if (root.trimAsked >= 0) {
            trimmer.big = true
            trimmer.command = Capture.frameCommand(root.trimPath, Math.min(root.trimAsked, Math.max(0, root.trimLength - 0.1)), 960, "trim-" + Date.now())
            root.trimAsked = -1
        } else if (root.strip.length < root.stripCount) {
            trimmer.big = false
            trimmer.command = Capture.frameCommand(root.trimPath, (root.strip.length + 0.5) * root.trimLength / root.stripCount, 160, "strip-" + Date.now())
        } else {
            return
        }

        trimmer.path = root.trimPath
        trimmer.running = true
    }

    Command {
        id: trimmer

        property bool big: false
        property string path: ""

        stdout: StdioCollector { id: trimmerAnswer }

        onExited: (exitCode, exitStatus) => {
            const picture = Capture.printedPath(trimmerAnswer.text)

            if (trimmer.path !== root.trimPath) {
                if (picture !== "")
                    Quickshell.execDetached(Capture.deleteCommand(picture))
            } else if (trimmer.big) {
                const old = root.trimFrame
                if (picture !== "")
                    root.trimFrame = picture
                if (old !== "" && picture !== "")
                    Quickshell.execDetached(Capture.deleteCommand(old))
            } else {
                root.strip = root.strip.concat([picture])
            }

            Qt.callLater(root.nextFrame)
        }
    }

    function trim(from, to) {
        if (root.trimming || root.trimPath === "")
            return
        root.trimming = true
        root.trimError = ""
        cutter.command = Capture.trimCommand(root.trimPath, from, to)
        cutter.running = true
    }

    function cancelTrim() {
        if (root.trimming)
            cutter.signal(15)
        root.trimPath = ""
    }

    Command {
        id: cutter
        stdout: StdioCollector { id: cutterAnswer }
        stderr: StdioCollector { id: cutterError }
        onExited: (exitCode, exitStatus) => {
            const path = Capture.printedPath(cutterAnswer.text)
            const wanted = root.trimPath !== ""

            root.trimming = false

            if (!wanted)
                return
            if (exitCode !== 0 || path === "") {
                console.warn("[Capture] Trimming failed:", String(cutterError.text).trim())
                root.trimError = "Trimming did not work. The recording is as it was."
                return
            }

            root.trimPath = ""
            root.show(path, "", false)
        }
    }
}
