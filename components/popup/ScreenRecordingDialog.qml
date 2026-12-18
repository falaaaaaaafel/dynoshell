
import QtQuick
import "../animations"
import "../animations/containers"
import "controlCentre"

Item {
    id: root

    required property var settings
    required property real sharedSurfaceRadius

    required property bool open
    required property bool closing

    required property bool microphoneEnabled
    required property bool recordingBusy

    signal microphoneToggled(bool enabled)
    signal closeRequested()
    signal closeAnimationFinished()

    visible: root.open || root.closing
    z: 60

    // =================================
    // BACKDROP
    // =================================

    Rectangle {
        id: backdrop

        anchors.fill: parent

        color: root.settings.popupColors.common.scrim

        opacity:
            root.open
            ? root.settings.controlCentrePowerDialogBackdropOpacity
            : 0

        Behavior on opacity {
            enabled:
                root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                id: backdropFade

                settings: root.settings
                channel: "dialog-fade"
            }
        }

        TapHandler {
        acceptedButtons: Qt.LeftButton
        enabled: root.open

        onTapped: (eventPoint, button) => {
            const localPoint = dialogSurface.mapFromItem(
                null,
                eventPoint.scenePosition.x,
                eventPoint.scenePosition.y
            )

            // Do not close the dialog when the click
            // lands inside the dialog surface.
            if (dialogSurface.contains(localPoint))
                return

            root.closeRequested()
        }
    }
    }

    // =================================
    // DIALOG REVEAL
    // =================================

    MotionReveal {
        anchors.fill: parent

        settings: root.settings
        active: root.open
        profile: "dialog"

        externalTransitionRunning:
            backdropFade.running

        onTransitionFinished: function(isActive) {
            if (!isActive && root.closing)
                root.closeAnimationFinished()
        }

        Rectangle {
            id: dialogSurface

            width: Math.min(
                root.settings.controlCentrePowerDialogMaxWidth,
                Math.max(
                    0,
                    parent.width
                    - root.settings.controlCentrePowerDialogInset * 2
                )
            )

            height:
                dialogContent.implicitHeight
                + root.settings.controlCentrePowerDialogContentInset * 2

            anchors.centerIn: parent

            radius:
                root.settings.popupContentRadius(
                    root.sharedSurfaceRadius,
                    root.settings.controlCentrePowerDialogContentInset,
                    0,
                    width,
                    height
                )

            color:
                root.settings.popupColors.controlCentre.elevated

            border.width:
                root.settings.surfaceOutlineEnabled
                ? root.settings.surfaceOutlineWidth
                : 0

            border.color:
                root.settings.popupColors.controlCentre.outline

            // =================================
            // CONTENT
            // =================================

            Column {
                id: dialogContent

                x: root.settings.controlCentrePowerDialogContentInset
                y: root.settings.controlCentrePowerDialogContentInset

                width:
                    parent.width
                    - root.settings.controlCentrePowerDialogContentInset * 2

                spacing:
                    root.settings.controlCentrePowerDialogSpacing

                Text {
                    textFormat: Text.PlainText
                    width: parent.width

                    text: "Screen Recording"

                    color:
                        root.settings.popupColors.controlCentre.text

                    font.family: root.settings.fontFamily
                    font.pixelSize:
                        root.settings.controlCentrePowerDialogTitleFontSize

                    font.weight: Font.Medium
                }

                Row {
                    id: microphoneRow

                    width: parent.width

                    spacing:
                        root.settings.controlCentrePowerDialogSpacing

                    height:
                        Math.max(
                            microphoneLabel.implicitHeight,
                            microphoneSwitch.height
                        )

                    Text {
                        textFormat: Text.PlainText
                        id: microphoneLabel

                        text: "Microphone"

                        color:
                            root.settings.popupColors.controlCentre.text

                        font.family: root.settings.fontFamily
                        font.pixelSize:
                            root.settings.controlCentrePowerDialogFontSize

                        anchors.verticalCenter: parent.verticalCenter
                    }

                    Item {
                        width: Math.max(
                            0,
                            microphoneRow.width
                            - microphoneLabel.implicitWidth
                            - microphoneSwitch.width
                            - microphoneRow.spacing
                        )

                        height: 1
                    }

                    ConnectivityToggle {
                        id: microphoneSwitch

                        settings: root.settings

                        checked: root.microphoneEnabled

                        available: !root.recordingBusy

                        onToggled:
                            root.microphoneToggled(checked)
                    }
                }

                Text {
                    textFormat: Text.PlainText
                    width: parent.width

                    text:
                        root.recordingBusy
                        ? "Stop the current recording before changing this setting."
                        : "Include microphone audio in your screen recordings."

                    color:
                        root.settings.popupColors.controlCentre.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize:
                        root.settings.controlCentrePowerDialogFontSize

                    wrapMode: Text.WordWrap
                }

                Row {
                    width: parent.width

                    height:
                        root.settings.controlCentrePowerDialogButtonHeight

                    Item {
                        width:
                            parent.width
                            - doneButton.width

                        height: 1
                    }

                    Rectangle {
                        id: doneButton

                        width:
                            root.settings.controlCentrePowerDialogButtonWidth

                        height: parent.height

                        radius:
                            root.settings.capsuleRadius(width, height)

                        color:
                            root.settings.popupColors.controlCentre.accent

                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent

                            text: "Done"

                            color:
                                root.settings.popupColors.common.textOnAccent

                            font.family: root.settings.fontFamily
                            font.pixelSize:
                                root.settings.controlCentrePowerDialogFontSize

                            font.weight: Font.Medium
                        }

                        TapHandler {
                            acceptedButtons: Qt.LeftButton

                            onTapped:
                                root.closeRequested()
                        }
                    }
                }
            }
        }
    }
}
