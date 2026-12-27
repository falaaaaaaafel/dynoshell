import QtQuick
import "../theme"
import "../data/Capture.js" as Capture

// One screen of the screenshot bar: the frozen picture, what is chosen, all
// around it dimmed, and on the screen with the keyboard the bar.
Item {
    id: root

    required property var settings
    required property var manager
    required property string screenName

    signal folderRequested()

    readonly property bool hasBar: root.screenName === root.manager.barScreen
    readonly property var mode: root.manager.mode
    readonly property var bounds: ({ width: root.width, height: root.height })
    readonly property bool recordingNow: root.manager.recording && root.mode.kind === "video"

    readonly property var area: root.mode.what === "area" && root.manager.areaScreen === root.screenName ? root.manager.area : null
    readonly property var pointed: root.mode.what === "window" && root.manager.pointed !== null && root.manager.pointed.screen === root.screenName ? root.manager.pointed : null
    readonly property bool wholeScreen: root.mode.what === "screen" && (root.manager.areaScreen || root.manager.barScreen) === root.screenName
    readonly property var hole: root.recordingNow || root.wholeScreen ? { x: 0, y: 0, width: root.width, height: root.height }
        : root.pointed !== null ? Capture.onScreen(root.pointed, root.bounds) : Capture.bigEnough(root.area) ? root.area : null

    readonly property bool dragging: pointer.part !== ""
    property bool optionsOpen: false
    onModeChanged: root.optionsOpen = false

    // For tests.
    readonly property alias bar: barLoader.item
    readonly property alias options: optionsLoader.item

    Keys.onPressed: event => {
        const step = event.modifiers & Qt.ShiftModifier ? 10 : 1
        const by = { [Qt.Key_Left]: [-step, 0], [Qt.Key_Right]: [step, 0], [Qt.Key_Up]: [0, -step], [Qt.Key_Down]: [0, step] }[event.key]

        if (event.key === Qt.Key_Escape) {
            if (root.optionsOpen)
                root.optionsOpen = false
            else
                root.manager.close()
        } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.manager.take()
        } else if (event.key === Qt.Key_Space && root.mode.what !== "screen") {
            // As on a Mac: from an area to a window and back.
            root.manager.choose(root.mode.kind + (root.mode.what === "area" ? "-window" : "-area"))
        } else if (by && root.mode.what === "area" && root.manager.area !== null) {
            root.manager.select(root.manager.areaScreen, Capture.moved(root.manager.area, by[0], by[1], root.manager.boundsOf(root.manager.areaScreen)))
        } else {
            return
        }

        event.accepted = true
    }

    // A photo is of this moment: the screen stands still.
    Image {
        anchors.fill: parent
        visible: root.mode.kind === "photo"
        source: root.manager.stills.urlFor(root.screenName)
        cache: false
        smooth: false
    }

    Repeater {
        model: 4

        Rectangle {
            required property int index
            readonly property var box: Capture.around(root.hole, root.bounds)[index] || null

            visible: box !== null
            x: box ? box.x : 0
            y: box ? box.y : 0
            width: box ? box.width : 0
            height: box ? box.height : 0
            color: "#70000000"
        }
    }

    // The window under the pointer.
    Rectangle {
        visible: root.pointed !== null && !root.recordingNow
        x: root.pointed ? root.pointed.x : 0
        y: root.pointed ? root.pointed.y : 0
        width: root.pointed ? root.pointed.width : 0
        height: root.pointed ? root.pointed.height : 0
        color: Qt.alpha(root.settings.islandColors.common.accent, 0.22)
        border.width: 2
        border.color: root.settings.islandColors.common.accent
    }

    MouseArea {
        id: pointer

        // What is being dragged: a part of the selection, or "new".
        property string part: ""
        property var before: null
        property point from: Qt.point(0, 0)
        readonly property int reach: 9

        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton

        property string over: ""
        // This press only put the options away.
        property bool closedMenu: false

        cursorShape: {
            if (root.recordingNow)
                return Qt.ArrowCursor
            if (root.mode.what === "window")
                return Qt.PointingHandCursor
            if (root.mode.what === "screen")
                return Qt.ArrowCursor
            switch (pointer.part || pointer.over) {
            case "inside": return pointer.part === "" ? Qt.OpenHandCursor : Qt.ClosedHandCursor
            case "left": case "right": return Qt.SizeHorCursor
            case "top": case "bottom": return Qt.SizeVerCursor
            case "top-left": case "bottom-right": return Qt.SizeFDiagCursor
            case "top-right": case "bottom-left": return Qt.SizeBDiagCursor
            }
            return Qt.CrossCursor
        }

        function look(x, y) {
            if (root.mode.what === "window") {
                const found = Capture.windowAt(root.manager.windows[root.screenName] || [], x, y)
                const now = root.manager.pointed
                if (found ? !now || now.address !== found.address || now.screen !== root.screenName : now)
                    root.manager.pointed = found ? Object.assign({ screen: root.screenName }, found) : null
            } else if (root.mode.what === "screen") {
                root.manager.areaScreen = root.screenName
            } else {
                pointer.over = Capture.partAt(root.area, x, y, pointer.reach)
            }
        }

        onPressed: mouse => {
            pointer.closedMenu = root.optionsOpen
            root.optionsOpen = false
            if (pointer.closedMenu || root.recordingNow || root.mode.what !== "area") {
                pointer.look(mouse.x, mouse.y)
                return
            }
            pointer.before = root.area
            pointer.from = Qt.point(mouse.x, mouse.y)
            pointer.part = Capture.partAt(root.area, mouse.x, mouse.y, pointer.reach) || "new"
        }

        onPositionChanged: mouse => {
            const dx = mouse.x - pointer.from.x, dy = mouse.y - pointer.from.y

            if (pointer.part === "")
                pointer.look(mouse.x, mouse.y)
            else if (pointer.part === "new")
                root.manager.select(root.screenName, Capture.between(pointer.from.x, pointer.from.y, mouse.x, mouse.y, root.bounds))
            else if (pointer.part === "inside")
                root.manager.select(root.screenName, Capture.moved(pointer.before, dx, dy, root.bounds))
            else
                root.manager.select(root.screenName, Capture.resized(pointer.before, pointer.part, dx, dy, root.bounds))
        }

        onReleased: mouse => {
            // A click beside the selection leaves it as it was.
            if (pointer.part === "new" && root.manager.areaScreen === root.screenName && !Capture.bigEnough(root.manager.area))
                root.manager.area = pointer.before
            pointer.part = ""
            pointer.look(mouse.x, mouse.y)
        }
        onCanceled: pointer.part = ""

        onClicked: {
            if (root.mode.what !== "area" && !root.recordingNow && !pointer.closedMenu)
                root.manager.take()
        }
        onDoubleClicked: mouse => {
            if (root.mode.what === "area" && Capture.partAt(root.area, mouse.x, mouse.y, 0) !== "")
                root.manager.take()
        }
    }

    // ---- the selection

    Item {
        id: frame

        visible: Capture.bigEnough(root.area) && !root.recordingNow
        x: root.area ? root.area.x : 0
        y: root.area ? root.area.y : 0
        width: root.area ? root.area.width : 0
        height: root.area ? root.area.height : 0

        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            color: "transparent"
            border.width: 1
            border.color: "white"
        }

        Repeater {
            model: [[0, 0], [0.5, 0], [1, 0], [0, 0.5], [1, 0.5], [0, 1], [0.5, 1], [1, 1]]

            Rectangle {
                required property var modelData

                width: 9
                height: 9
                radius: 4.5
                x: modelData[0] * frame.width - 4.5
                y: modelData[1] * frame.height - 4.5
                color: "white"
                border.width: 1
                border.color: "#60000000"
                antialiasing: true
            }
        }

        // Its size, while it changes and as long as there is no bar.
        Rectangle {
            visible: root.dragging || root.manager.quick
            width: sizeText.implicitWidth + 16
            height: 24
            radius: 12
            color: "#C0000000"
            anchors.horizontalCenter: parent.horizontalCenter
            y: frame.y + frame.height + height + 12 <= root.height ? frame.height + 10 : frame.height - height - 10

            Text {
                textFormat: Text.PlainText
                id: sizeText
                anchors.centerIn: parent
                text: Math.round(frame.width) + " × " + Math.round(frame.height) + (root.manager.quick && !root.dragging ? "  ·  Enter" : "")
                color: "white"
                font.family: root.settings.fontFamily
                font.pixelSize: root.settings.textSize(12)
                font.features: ({ "tnum": 1 })
            }
        }
    }

    // ---- the bar

    // Said where it is seen: below the pointer's work, above the bar.
    Rectangle {
        visible: text.text !== "" && !root.dragging
        anchors.horizontalCenter: parent.horizontalCenter
        y: barLoader.active ? barLoader.y - height - 12 : root.height - height - 48
        width: text.implicitWidth + 24
        height: 30
        radius: 15
        color: "#C0000000"

        Text {
            textFormat: Text.PlainText
            id: text
            anchors.centerIn: parent
            text: !root.hasBar || root.optionsOpen ? "" : root.manager.quick
                ? (root.manager.area === null ? "Drag over what you want to capture. Escape cancels." : "") : root.manager.hint
            color: "white"
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(12)
        }
    }

    Loader {
        id: barLoader

        active: root.hasBar && !root.manager.quick
        // Out of the way while the selection is drawn under it.
        opacity: root.dragging ? 0.25 : 1
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(root.height - height - 48)

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 120 }
        }

        sourceComponent: CaptureBar {
            settings: root.settings
            manager: root.manager
            optionsOpen: root.optionsOpen
            onOptionsRequested: root.optionsOpen = !root.optionsOpen
        }
    }

    Loader {
        id: optionsLoader

        active: root.optionsOpen && barLoader.active
        x: Math.round(Math.min(root.width - width - 12, barLoader.x + (barLoader.item ? barLoader.item.optionsX : 0) - width / 2))
        y: Math.round(Math.max(12, barLoader.y - height - 10))

        sourceComponent: CaptureOptions {
            settings: root.settings
            manager: root.manager
            maximumHeight: barLoader.y - 24
            onFolderRequested: root.folderRequested()
        }
    }
}
