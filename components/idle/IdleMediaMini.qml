import QtQuick
import QtQuick.Effects

// Mini media display for the idle surface: rounded artwork, title and artist,
// and a small level animation while playing.
Item {
    id: root

    required property var settings

    required property string title
    required property string artist
    required property url artUrl
    required property bool playing

    readonly property color foreground: settings.idleColors.clockColor
    readonly property color secondary: settings.idleColors.dateColor

    readonly property real artSize: Math.min(height, 40)

    Image {
        id: artSource

        width: root.artSize
        height: root.artSize

        visible: false

        source: root.artUrl
        sourceSize: Qt.size(root.artSize * 2, root.artSize * 2)
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }

    Item {
        id: artMask

        width: root.artSize
        height: root.artSize

        visible: false
        layer.enabled: true

        Rectangle {
            anchors.fill: parent
            radius: Math.round(root.artSize * 0.28)
        }
    }

    Rectangle {
        id: artFallback

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        width: root.artSize
        height: root.artSize
        radius: Math.round(root.artSize * 0.28)

        visible: artSource.status !== Image.Ready

        color: Qt.rgba(root.secondary.r, root.secondary.g, root.secondary.b, 0.25)

        Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: "♪"
            color: root.foreground
            font.pixelSize: root.artSize * 0.5
        }
    }

    MultiEffect {
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        width: root.artSize
        height: root.artSize

        visible: artSource.status === Image.Ready

        source: artSource

        maskEnabled: true
        maskSource: artMask
    }

    Column {
        anchors.left: parent.left
        anchors.leftMargin: root.artSize + 10
        anchors.right: bars.left
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter

        spacing: 1

        Text {
            textFormat: Text.PlainText
            width: parent.width

            text: root.title

            color: root.foreground

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.clockFontSize - 2
            font.weight: root.settings.mediumFontWeight

            elide: Text.ElideRight
            maximumLineCount: 1
        }

        Text {
            textFormat: Text.PlainText
            width: parent.width

            visible: text.length > 0

            text: root.artist

            color: root.secondary

            font.family: root.settings.fontFamily
            font.pixelSize: root.settings.dateFontSize

            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    // Level bars: animated while playing, flat when paused.
    Row {
        id: bars

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        spacing: 3

        Repeater {
            model: 4

            delegate: Rectangle {
                id: bar

                required property int index

                width: 3
                height: root.playing ? 6 + animated : 6
                radius: 1.5

                color: root.foreground

                property real animated: 0

                anchors.verticalCenter: parent ? parent.verticalCenter : undefined

                SequentialAnimation on animated {
                    running:
                        root.playing
                        && root.visible
                        && root.settings.motion.global.motionEnabled

                    loops: Animation.Infinite

                    NumberAnimation {
                        to: 10 + (bar.index % 2) * 4
                        duration: 320 + bar.index * 70
                        easing.type: Easing.InOutSine
                    }

                    NumberAnimation {
                        to: 0
                        duration: 320 + bar.index * 70
                        easing.type: Easing.InOutSine
                    }
                }
            }
        }
    }
}
