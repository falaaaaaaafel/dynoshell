import QtQuick
import "../media"

// Mini player in the pill module: a round cover and a small waveform. Visible
// while a player has a track (playing or paused). Clicking opens the Control
// Centre, which holds the full player card.
Item {
    id: root

    required property var settings

    property bool present: false
    property bool playing: false
    property url artUrl: ""

    property bool active: false

    signal activated(string moduleId)

    readonly property real artSize: Math.round(settings.moduleHeight * 0.62)

    readonly property bool highlighted:
        active || pointerHover.hovered || pointerTap.pressed

    readonly property color accent:
        settings.mediaTinted(settings.pillColors.moduleIconColor, 1.0)

    // Takes no room while there is nothing to show.
    visible: present
    implicitWidth: present ? row.implicitWidth + 8 : 0
    implicitHeight: settings.moduleHeight

    width: implicitWidth
    height: implicitHeight

    Accessible.name: "Media player"

    z: highlighted ? 1 : 0

    Row {
        id: row

        anchors.centerIn: parent
        spacing: 7

        CircleArtwork {
            settings: root.settings

            anchors.verticalCenter: parent.verticalCenter

            diameter: root.artSize
            source: root.artUrl

            glyphColor: root.settings.pillColors.moduleIconColor

            opacity: root.playing ? 1.0 : 0.7
        }

        Waveform {
            settings: root.settings

            anchors.verticalCenter: parent.verticalCenter

            barCount: 5
            barWidth: 2.5
            barSpacing: 2.5
            maxHeight: Math.round(root.artSize * 0.8)
            restHeight: 2.5

            playing: root.playing
            color: root.highlighted
                ? root.settings.pillColors.activeColor
                : root.accent
        }
    }

    HoverHandler {
        id: pointerHover

        enabled: root.present

        blocking: false

        cursorShape: Qt.PointingHandCursor
    }

    TapHandler {
        id: pointerTap

        enabled: root.present

        acceptedButtons: Qt.LeftButton

        onTapped: root.activated("control-centre")
    }
}
