import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../data/Capture.js" as Capture

// The small picture of what was captured, in the corner for a few seconds: a
// click opens it, it can be dragged into an app, a swipe to the right puts it
// away and a right click says what else can be done.
PanelWindow {
    id: root

    required property var settings
    // CaptureManager.
    required property var manager

    readonly property var file: root.manager.file
    readonly property bool shown: root.file !== null && root.file.picture !== "" && root.manager.phase === ""
    property bool menuOpen: false

    // Milliseconds it stays. It waits while the pointer is on it.
    property int stay: 5000

    onFileChanged: {
        root.menuOpen = false
        card.swipe = 0
        card.dropping = false
        card.Drag.active = false
    }
    onShownChanged: {
        if (root.shown) {
            root.screen = root.manager.screenNamed(root.file.screen)
            arrive.restart()
        }
    }

    visible: root.shown

    anchors {
        right: true
        bottom: true
    }

    implicitWidth: 300
    implicitHeight: 440

    color: "transparent"
    surfaceFormat.opaque: false
    exclusionMode: ExclusionMode.Ignore

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "dynoshell-thumbnail"
    WlrLayershell.keyboardFocus: root.menuOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    mask: Region {
        Region { item: card }
        Region { item: root.menuOpen ? menu : null }
    }

    // For tests.
    readonly property alias cardItem: card
    readonly property alias menuItem: menu

    Timer {
        interval: root.stay
        running: root.shown && !area.containsMouse && !menuHover.hovered && !card.dropping && picture.status !== Image.Loading
        onTriggered: leave.restart()
    }

    Item {
        id: card

        readonly property real edge: 20
        readonly property size fit: {
            const w = picture.implicitWidth || 16, h = picture.implicitHeight || 10
            const scale = Math.min(216 / w, 150 / h)
            return Qt.size(Math.max(96, Math.round(w * scale)), Math.max(64, Math.round(h * scale)))
        }

        // How far to the right: on its way in, swiped, on its way out.
        property real swipe: 0
        property real away: 0
        property bool dropping: false

        width: fit.width
        height: fit.height
        x: root.width - width - edge + swipe + away
        y: root.height - height - edge
        opacity: dropping ? 0.4 : 1

        NumberAnimation on away {
            id: arrive
            running: false
            from: root.settings.motion.global.motionEnabled ? 260 : 0
            to: 0
            duration: root.settings.motion.global.motionEnabled ? 260 : 0
            easing.type: Easing.OutCubic
        }

        NumberAnimation on away {
            id: leave
            running: false
            to: 300
            duration: root.settings.motion.global.motionEnabled ? 200 : 0
            easing.type: Easing.InCubic
            onFinished: root.manager.forgetFile()
        }

        Behavior on swipe {
            enabled: !area.pressed && root.settings.motion.global.motionEnabled
            NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            radius: 11
            color: "#1A1A1A"
            layer.enabled: true
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: "#90000000"
                shadowBlur: 0.7
                shadowVerticalOffset: 4
            }
        }

        Item {
            id: face

            anchors.fill: parent

            Image {
                id: picture

                anchors.fill: parent
                source: root.file !== null ? root.file.picture : ""
                // A photo that was drawn on has the same name.
                cache: false
                asynchronous: true
                fillMode: Image.PreserveAspectFit
                layer.enabled: true
                layer.effect: MultiEffect {
                    maskEnabled: true
                    maskThresholdMin: 0.5
                    maskSource: roundMask
                }
            }

            Item {
                id: roundMask
                anchors.fill: parent
                visible: false
                layer.enabled: true
                Rectangle { anchors.fill: parent; radius: 10 }
            }

            // A recording.
            Rectangle {
                visible: root.file !== null && root.file.video
                anchors.centerIn: parent
                width: 40
                height: 40
                radius: 20
                color: "#A0000000"

                Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: 1
                    text: "▶"
                    color: "white"
                    font.pixelSize: 16
                }
            }
        }

        Rectangle {
            anchors.fill: parent
            anchors.margins: -1
            radius: 11
            color: "transparent"
            border.width: area.containsMouse ? 2 : 1
            border.color: area.containsMouse ? root.settings.islandColors.common.accent : "#60FFFFFF"
        }

        Drag.dragType: Drag.Automatic
        Drag.supportedActions: Qt.CopyAction
        Drag.mimeData: root.file !== null ? ({ "text/uri-list": Capture.uri(root.file.path) }) : ({})
        Drag.hotSpot.x: width / 2
        Drag.hotSpot.y: height / 2

        // Whether an app took it is not said on Wayland (always "ignored"), so it
        // stays as long as it would have.
        Drag.onDragFinished: card.dropping = false

        MouseArea {
            id: area

            property point from: Qt.point(0, 0)
            // "swipe", "drag" or "" as long as it may still be a click.
            property string what: ""

            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor

            onPressed: mouse => {
                // In the window: the card moves under the pointer.
                area.from = area.mapToItem(null, mouse.x, mouse.y)
                area.what = ""
            }

            onPositionChanged: mouse => {
                if (!(mouse.buttons & Qt.LeftButton))
                    return

                const at = area.mapToItem(null, mouse.x, mouse.y)
                const dx = at.x - area.from.x, dy = at.y - area.from.y

                if (area.what === "" && Math.hypot(dx, dy) > 10) {
                    area.what = dx > Math.abs(dy) ? "swipe" : "drag"
                    if (area.what === "drag") {
                        card.dropping = true
                        face.grabToImage(result => {
                            card.Drag.imageSource = result.url
                            if (card.dropping)
                                card.Drag.active = true
                        }, Qt.size(card.width * 0.7, card.height * 0.7))
                    }
                }

                if (area.what === "swipe")
                    card.swipe = Math.max(0, dx)
            }

            onReleased: {
                if (area.what === "swipe" && card.swipe > 60)
                    leave.restart()
                else
                    card.swipe = 0
                if (!card.Drag.active)
                    card.dropping = false
            }

            onCanceled: card.swipe = 0

            onClicked: mouse => {
                if (area.what !== "")
                    return
                if (mouse.button === Qt.RightButton)
                    root.menuOpen = !root.menuOpen
                else
                    root.manager.act("edit")
            }
        }
    }

    ChoiceMenu {
        id: menu

        visible: root.menuOpen
        focus: root.menuOpen

        HoverHandler { id: menuHover }

        width: 200
        x: root.width - width - card.edge
        y: card.y - height - 8

        settings: root.settings
        heading: root.file !== null ? Capture.fileName(root.file.path) : ""
        choices: root.file === null ? [] : [
            { id: "edit", label: root.file.video ? "Trim" : "Draw on it" },
            { id: "open", label: "Open" },
            { id: "copy", label: "Copy" }
        ].concat(root.file.temporary ? [] : [{ id: "folder", label: "Open the folder" }]).concat([{ id: "delete", label: "Delete" }])

        onPicked: id => root.manager.act(id)
        onCloseRequested: root.menuOpen = false
    }
}
