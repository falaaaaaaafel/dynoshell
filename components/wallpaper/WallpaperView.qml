import QtQuick
import "../data/Wallpaper.js" as Wallpaper

// One screen's wallpaper: a colour, the picture fitted as chosen, and an
// optional dimming layer. The picture is decoded once, in the background, at
// no more than the screen's pixels (fill, fit, stretch) and not kept in the
// image cache. When the picture changes, the new one fades in over the old
// one, and the old one is then let go.
Item {
    id: root

    property string path: ""
    property string fillName: "fill"
    property color backgroundColor: "#101014"
    property real dim: 0
    // Physical pixels per logical pixel of the screen.
    property real pixelRatio: 1
    property bool animate: true

    readonly property var mode: Wallpaper.fill(root.fillName)
    readonly property size decodeSize: root.mode.screenSized
        ? Qt.size(Math.round(root.width * root.pixelRatio), Math.round(root.height * root.pixelRatio))
        : Qt.size(-1, -1)

    // Which of the two images shows the current picture.
    property bool frontIsA: true
    readonly property Image front: root.frontIsA ? imageA : imageB
    readonly property Image back: root.frontIsA ? imageB : imageA
    readonly property bool ready: root.path === "" || root.front.status === Image.Ready

    function fillMode() {
        switch (root.mode.fillMode) {
        case "PreserveAspectFit": return Image.PreserveAspectFit
        case "Stretch": return Image.Stretch
        case "Pad": return Image.Pad
        case "Tile": return Image.Tile
        default: return Image.PreserveAspectCrop
        }
    }

    onPathChanged: {
        // The new picture loads in the back image; it comes forward when ready.
        root.back.source = Wallpaper.fileUrl(root.path)
        if (root.path === "") {
            fade.stop()
            root.front.source = ""
            root.problem = ""
        }
    }

    Rectangle {
        anchors.fill: parent
        color: root.backgroundColor
    }

    Image {
        id: imageA

        anchors.fill: parent
        asynchronous: true
        cache: false
        smooth: true
        mipmap: false
        fillMode: root.fillMode()
        sourceSize: root.decodeSize
        opacity: 1
        z: root.frontIsA ? 0 : 1

        onStatusChanged: root.loaded(imageA)
    }

    Image {
        id: imageB

        anchors.fill: parent
        asynchronous: true
        cache: false
        smooth: true
        mipmap: false
        fillMode: root.fillMode()
        sourceSize: root.decodeSize
        opacity: 0
        z: root.frontIsA ? 1 : 0

        onStatusChanged: root.loaded(imageB)
    }

    // Set when a picture cannot be loaded (the old one stays).
    property string problem: ""

    function loaded(image) {
        if (image === root.back && image.status === Image.Error) {
            root.problem = "The picture could not be loaded: " + root.path
            console.warn("[Wallpaper]", root.problem)
            // Let the broken file go, so a later size change does not read it again.
            image.source = ""
            return
        }

        if (image !== root.back || image.status !== Image.Ready)
            return

        root.problem = ""

        if (root.animate && root.front.status === Image.Ready) {
            image.opacity = 0
            fade.target = image
            fade.restart()
        } else {
            root.swap()
        }
    }

    function swap() {
        const old = root.front
        const next = root.back
        fade.stop()
        next.opacity = 1
        old.opacity = 0
        root.frontIsA = !root.frontIsA
        // The picture that went away is not kept in memory.
        old.source = ""
    }

    NumberAnimation {
        id: fade

        property: "opacity"
        from: 0
        to: 1
        duration: 450
        easing.type: Easing.OutCubic

        onFinished: root.swap()
    }

    Rectangle {
        anchors.fill: parent
        visible: root.dim > 0
        color: "black"
        opacity: root.dim
    }

    Component.onCompleted: if (root.path !== "") root.front.source = Wallpaper.fileUrl(root.path)
}
