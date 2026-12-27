import QtQuick
import "../theme"
import "../data/Capture.js" as Capture

// Cuts the start and the end off a recording. What is under a handle is shown
// large; the pictures come from ffmpeg (CaptureManager), nothing is played here.
Item {
    id: root

    required property var settings
    required property var manager

    readonly property var colours: root.settings.islandColors.common
    readonly property real length: root.manager.trimLength

    property real from: 0
    property real to: 0

    // The least that stays.
    readonly property real least: Math.min(0.5, root.length)

    onLengthChanged: {
        root.from = 0
        root.to = root.length
        if (root.length > 0)
            root.manager.askFrame(0)
    }

    function put(start, second) {
        if (start)
            root.from = Capture.clamp(second, 0, root.to - root.least)
        else
            root.to = Capture.clamp(second, root.from + root.least, root.length)
        root.manager.askFrame(start ? root.from : root.to)
    }

    readonly property bool changed: root.from > 0.05 || root.to < root.length - 0.05

    Keys.onEscapePressed: root.manager.cancelTrim()
    Keys.onReturnPressed: if (root.changed) root.manager.trim(root.from, root.to)

    Rectangle {
        id: view

        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: strip.top; margins: 16 }
        radius: 10
        color: "black"

        Image {
            anchors.fill: parent
            source: root.manager.trimFrame !== "" ? Capture.uri(root.manager.trimFrame) : ""
            fillMode: Image.PreserveAspectFit
            asynchronous: true
            // The last one stays until the next is there.
            retainWhileLoading: true
        }
    }

    Item {
        id: strip

        anchors { left: parent.left; right: parent.right; bottom: buttons.top; leftMargin: 28; rightMargin: 28; bottomMargin: 14 }
        height: 52

        function xOf(second) { return root.length > 0 ? second / root.length * width : 0 }

        Row {
            anchors.fill: parent

            Repeater {
                model: root.manager.stripCount

                Rectangle {
                    required property int index

                    width: strip.width / root.manager.stripCount
                    height: strip.height
                    color: root.colours.pressed
                    clip: true

                    Image {
                        anchors.fill: parent
                        source: root.manager.strip[parent.index] ? Capture.uri(root.manager.strip[parent.index]) : ""
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
            }
        }

        // What goes.
        Rectangle { width: strip.xOf(root.from); height: parent.height; color: "#B0000000" }
        Rectangle { x: strip.xOf(root.to); width: parent.width - x; height: parent.height; color: "#B0000000" }

        Rectangle {
            x: strip.xOf(root.from)
            width: strip.xOf(root.to) - x
            height: parent.height
            color: "transparent"
            border.width: 3
            border.color: root.colours.accent
        }

        Repeater {
            model: 2

            Rectangle {
                id: handle

                required property int index
                readonly property bool start: index === 0

                x: start ? strip.xOf(root.from) - width : strip.xOf(root.to)
                y: -4
                width: 12
                height: strip.height + 8
                radius: 4
                color: root.colours.accent

                Accessible.role: Accessible.Slider
                Accessible.name: start ? "Start" : "End"

                Rectangle {
                    anchors.centerIn: parent
                    width: 2
                    height: 18
                    radius: 1
                    color: root.colours.textOnAccent
                }

                MouseArea {
                    property real grip: 0

                    anchors.fill: parent
                    anchors.margins: -6
                    enabled: root.length > 0 && !root.manager.trimming
                    cursorShape: Qt.SizeHorCursor
                    preventStealing: true
                    onPressed: mouse => grip = mapToItem(strip, mouse.x, 0).x - strip.xOf(handle.start ? root.from : root.to)
                    onPositionChanged: mouse => root.put(handle.start, (mapToItem(strip, mouse.x, 0).x - grip) / strip.width * root.length)
                }
            }
        }
    }

    Item {
        id: buttons

        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 16 }
        height: 36

        Text {
            textFormat: Text.PlainText
            anchors { left: parent.left; right: cancel.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
            elide: Text.ElideRight
            text: root.manager.trimError !== "" ? root.manager.trimError
                : root.manager.trimming ? "Trimming…"
                : root.length === 0 ? "Reading the recording…"
                : Capture.clock(root.from) + " – " + Capture.clock(root.to) + "   (" + Capture.clock(root.to - root.from) + ")"
            color: root.manager.trimError !== "" ? root.colours.error : root.colours.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(12)
            font.features: ({ "tnum": 1 })
        }

        TrimButton {
            id: cancel
            anchors.right: save.left
            anchors.rightMargin: 8
            text: "Cancel"
            onClicked: root.manager.cancelTrim()
        }

        TrimButton {
            id: save
            anchors.right: parent.right
            text: "Save trimmed copy"
            prominent: true
            enabled: root.changed && !root.manager.trimming
            onClicked: root.manager.trim(root.from, root.to)
        }
    }

    component TrimButton: Item {
        id: button

        property alias text: label.text
        property bool prominent: false
        signal clicked()

        width: label.implicitWidth + 32
        height: 36
        opacity: enabled ? 1 : 0.45

        Accessible.role: Accessible.Button
        Accessible.name: label.text
        Accessible.onPressAction: button.clicked()

        SmoothRectangle {
            anchors.fill: parent
            radius: 12
            smoothness: root.settings.cornerSmoothness
            color: button.prominent ? root.colours.accent : press.containsMouse ? root.colours.hover : root.colours.pressed
        }

        Text {
            textFormat: Text.PlainText
            id: label
            anchors.centerIn: parent
            color: button.prominent ? root.colours.textOnAccent : root.colours.text
            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.textSize(13)
        }

        MouseArea {
            id: press
            anchors.fill: parent
            hoverEnabled: true
            onClicked: button.clicked()
        }
    }
}
