import QtQuick
import "../../layout"

// Output volume and screen brightness. A row is dimmed and ignores input when
// its tool (wpctl / brightnessctl) did not answer.
Item {
    id: root

    required property var settings
    required property var manager

    property real sharedSurfaceRadius:
        settings.controlCentreRadius

    height: settings.controlCentreLevelsHeight

    readonly property int rowHeight: 34
    readonly property int minimumBrightness: 5

    Rectangle {
        anchors.fill: parent

        radius: root.settings.popupContentRadius(
            root.sharedSurfaceRadius,
            root.settings.controlCentrePadding,
            0,
            width,
            height
        )

        color: root.settings.popupColors.controlCentre.card

        antialiasing: true
    }

    Column {
        anchors.fill: parent
        anchors.margins: 10

        spacing: 6

        // =================================
        // VOLUME
        // =================================

        LevelRow {
            iconName: root.manager.volumeMuted || root.manager.volumeLevel === 0
                ? "volume-muted"
                : "volume"

            level: root.manager.volumeLevel
            available: root.manager.volumeAvailable
            dimmed: root.manager.volumeMuted

            onLevelRequested: percent => root.manager.setVolume(percent)
            onIconTapped: root.manager.toggleMute()
        }

        // =================================
        // BRIGHTNESS
        // =================================

        LevelRow {
            iconName: "brightness"

            level: root.manager.brightnessLevel
            available: root.manager.brightnessAvailable
            minimum: root.minimumBrightness

            onLevelRequested: percent => root.manager.setBrightness(percent)
        }
    }

    component LevelRow: Item {
        id: row

        required property string iconName
        required property int level

        property bool available: true
        property bool dimmed: false
        property int minimum: 0

        signal levelRequested(int percent)
        signal iconTapped()

        width: parent.width
        height: root.rowHeight

        opacity: row.available ? 1 : 0.45

        Item {
            id: iconButton

            width: row.height
            height: row.height

            AdaptiveIcon {
                anchors.centerIn: parent

                settings: root.settings

                width: 18
                height: 18

                source: root.settings.controlCentreAssetIconSource(row.iconName)

                tintColor: root.settings.popupColors.controlCentre.text
            }

            TapHandler {
                enabled: row.available

                onTapped: row.iconTapped()
            }
        }

        Item {
            id: track

            anchors.left: iconButton.right
            anchors.leftMargin: 4
            anchors.right: percentText.left
            anchors.rightMargin: 8
            anchors.verticalCenter: parent.verticalCenter

            height: row.height

            readonly property real ratio: Math.max(0, Math.min(1, row.level / 100))

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter

                width: parent.width
                height: 6
                radius: 3

                color: root.settings.popupColors.controlCentre.mediaProgressTrack

                Rectangle {
                    width: parent.width * track.ratio
                    height: parent.height
                    radius: parent.radius

                    color: root.settings.popupColors.controlCentre.accent

                    opacity: row.dimmed ? 0.4 : 1
                }
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter

                x: Math.max(0, Math.min(parent.width - width, parent.width * track.ratio - width / 2))

                width: 14
                height: 14
                radius: 7

                color: root.settings.popupColors.controlCentre.accent
            }

            MouseArea {
                anchors.fill: parent

                enabled: row.available

                cursorShape: Qt.PointingHandCursor

                function request(position) {
                    const ratio = Math.max(0, Math.min(1, position / width))

                    row.levelRequested(
                        Math.max(row.minimum, Math.round(ratio * 100))
                    )
                }

                onPressed: mouse => request(mouse.x)
                onPositionChanged: mouse => {
                    if (pressed)
                        request(mouse.x)
                }
            }
        }

        Text {
            id: percentText

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            width: 34

            horizontalAlignment: Text.AlignRight

            text: row.available ? row.level + "%" : "n/a"

            color: root.settings.popupColors.controlCentre.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }
    }
}
