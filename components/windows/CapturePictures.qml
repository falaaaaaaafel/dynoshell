import QtQuick
import Quickshell.Hyprland
import Quickshell.Wayland
import "../data/Capture.js" as Capture
import "../data/WindowActions.js" as WindowActions

// Makes the picture files of the screenshot bar: a part of a screen's still
// picture, or one window alone. CaptureManager drives it.
//
// Lives in a window that is shown (a picture needs one), 0x0 and clipped, so
// nothing of it is ever seen. Nothing is in it while the bar is closed.
Item {
    id: root

    width: 0
    height: 0
    clip: true

    // The scale of the window this is in.
    property real pixelRatio: 1

    // Turns an item into a picture; tests replace it, their window is never drawn.
    property var grabber: (item, size, done) => item.grabToImage(done, size)

    property var addresses: []
    // { address | url, path, done, ... }: what is being saved.
    property var job: null

    function want(list) {
        if (list.join() !== root.addresses.join())
            root.addresses = list
    }

    function clear() {
        root.addresses = []
        root.end(false)
    }

    function toplevel(address) {
        return Hyprland.toplevels.values.filter(t => WindowActions.address(t.address) === address)[0] || null
    }

    function saveWindow(address, path, done) {
        root.begin({ address: address, path: path, done: done })
        if (root.addresses.indexOf(address) < 0)
            root.addresses = root.addresses.concat([address])
        else
            root.tryWindow()
    }

    // `area` in logical pixels of a screen of the size `bounds`; null for all.
    function saveScreen(url, area, bounds, path, done) {
        root.begin({ url: url, area: area || { x: 0, y: 0, width: bounds.width, height: bounds.height }, bounds: bounds, path: path, done: done })
        if (url === "")
            root.end(false)
        else
            still.source = url
    }

    function begin(job) {
        root.end(false)
        root.job = job
        patience.restart()
    }

    function end(ok) {
        const job = root.job
        root.job = null
        patience.stop()
        still.source = ""
        if (job !== null)
            job.done(ok)
    }

    Timer {
        id: patience
        interval: 3000
        onTriggered: root.end(false)
    }

    // `item` clips; its first `pixels` become the picture, one for one.
    function grab(item, pixels) {
        const job = root.job
        const size = Capture.grabSize(pixels, root.pixelRatio)
        item.width = size.out.width
        item.height = size.out.height
        let started = false

        try {
            started = root.grabber(item, Qt.size(size.ask.width, size.ask.height), picture => {
                if (root.job === job)
                    root.end(!!picture && picture.saveToFile(job.path))
            })
        } catch (error) {
            console.warn("[Capture] No picture:", error)
        }

        if (!started)
            root.end(false)
    }

    // ---- a part of a screen

    Item {
        id: cutout

        clip: true

        Image {
            id: still

            asynchronous: false
            cache: false
            smooth: false

            onStatusChanged: {
                if (root.job === null || root.job.url === undefined)
                    return
                if (status === Image.Error)
                    root.end(false)
                if (status !== Image.Ready)
                    return

                const part = Capture.inPicture(root.job.area, root.job.bounds, { width: still.implicitWidth, height: still.implicitHeight })
                still.x = -part.x
                still.y = -part.y
                root.grab(cutout, part)
            }
        }
    }

    // ---- the windows

    function tryWindow() {
        if (root.job === null || root.job.address === undefined || root.job.asked)
            return

        for (let i = 0; i < copies.count; i++) {
            const copy = copies.itemAt(i)
            if (copy && copy.modelData === root.job.address && copy.view.hasContent) {
                root.job.asked = true
                root.grab(copy, Qt.size(copy.view.width, copy.view.height))
                return
            }
        }
    }

    Repeater {
        id: copies

        model: root.addresses

        Item {
            id: copy

            required property string modelData
            readonly property alias view: view

            clip: true

            ScreencopyView {
                id: view

                readonly property var client: root.toplevel(copy.modelData)

                captureSource: client ? client.wayland : null
                live: false
                paintCursor: false

                // Its real pixels, one for one.
                width: Math.max(1, sourceSize.width)
                height: Math.max(1, sourceSize.height)

                onHasContentChanged: Qt.callLater(root.tryWindow)
            }
        }
    }
}
