import QtQuick
import QtQuick.Effects

// Cover image cropped to a circle. Shows a note glyph on a soft disc while no
// image is available (no cover, still loading, load error).
Item {
    id: root

    required property var settings

    property url source: ""
    property real diameter: 32

    // Fallback colours; the parent passes the colours of its own surface.
    property color glyphColor: settings.idleColors.clockColor
    property color discColor: Qt.rgba(glyphColor.r, glyphColor.g, glyphColor.b, 0.18)

    // Optional thin ring (e.g. the artwork accent).
    property color ringColor: "transparent"
    property real ringWidth: 0

    implicitWidth: diameter
    implicitHeight: diameter
    width: diameter
    height: diameter

    readonly property bool ready: artSource.status === Image.Ready

    Image {
        id: artSource

        width: root.diameter
        height: root.diameter

        visible: false

        source: root.source
        sourceSize: Qt.size(root.diameter * 2, root.diameter * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Item {
        id: circleMask

        width: root.diameter
        height: root.diameter

        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            radius: width / 2
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2

        visible: !root.ready
        color: root.discColor

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent

            text: "♪"
            color: root.glyphColor
            font.pixelSize: root.diameter * 0.5
        }
    }

    MultiEffect {
        anchors.fill: parent

        visible: root.ready

        source: artSource

        maskEnabled: true
        maskSource: circleMask
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2

        visible: root.ringWidth > 0

        color: "transparent"
        border.width: root.ringWidth
        border.color: root.ringColor
    }
}
