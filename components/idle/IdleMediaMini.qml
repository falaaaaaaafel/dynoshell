import QtQuick
import "../media"

// Mini media player on the idle surface: the cover as a circle on the left,
// title and artist in the middle, a waveform on the right. Shown for as long
// as a player has a track, playing or paused.
Item {
    id: root

    required property var settings

    required property string title
    required property string artist
    required property url artUrl
    required property bool playing

    // Idle text colours, moved towards the artwork colour (see IslandSettings).
    readonly property color foreground:
        settings.mediaTinted(settings.idleColors.clockColor, 0.35)

    readonly property color secondary: settings.idleColors.dateColor

    readonly property color accent:
        settings.mediaTinted(settings.idleColors.clockColor, 1.0)

    readonly property real artSize: Math.min(height, 40)

    CircleArtwork {
        id: art

        settings: root.settings

        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter

        diameter: root.artSize
        source: root.artUrl

        glyphColor: root.foreground

        ringColor: root.accent
        ringWidth: root.settings.mediaAccentStrength > 0.02 ? 1.5 : 0

        opacity: root.playing ? 1.0 : 0.72

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }
    }

    Column {
        anchors.left: art.right
        anchors.leftMargin: 10
        anchors.right: wave.left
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

    Waveform {
        id: wave

        settings: root.settings

        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter

        playing: root.playing
        color: root.accent

        maxHeight: Math.min(root.height - 8, 22)
    }
}
