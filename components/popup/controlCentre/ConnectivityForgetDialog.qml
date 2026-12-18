
import QtQuick
import "../../animations"
import "../../animations/containers"

Item {
    id: root

    required property var settings
    required property var manager

    required property var network
    required property real sharedSurfaceRadius

    required property bool closing
    required property string errorText

    signal closeRequested()
    signal closeAnimationFinished()
    signal errorOccurred(string message)

    visible: root.network !== null

    z: 20

    // =================================
    // DIMMED BACKGROUND
    // =================================

    Rectangle {
        id: forgetBackdrop

        anchors.fill: parent

        radius: 0
        antialiasing: false

        color:
            root.settings.popupColors.common.scrim

        opacity:
            root.closing
            ? 0
            : root.settings.controlCentreForgetBackdropOpacity

        Behavior on opacity {
            enabled:
                root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                id: forgetBackdropFadeAnimation

                settings: root.settings
                channel: "dialog-fade"
            }
        }
    }

    MouseArea {
        anchors.fill: parent

        acceptedButtons: Qt.AllButtons

        onClicked: {}
    }

    // =================================
    // DIALOG REVEAL
    // =================================

    MotionReveal {
        id: forgetDialogReveal

        anchors.fill: parent

        settings: root.settings

        active:
            root.network !== null
            && !root.closing

        profile: "dialog"

        externalTransitionRunning:
            forgetBackdropFadeAnimation.running

        onTransitionFinished: function(isActive) {
            if (!isActive && root.closing)
                root.closeAnimationFinished()
        }

        Rectangle {
            id: forgetDialog

            width: Math.min(
                root.settings.controlCentreForgetDialogMaxWidth,
                Math.max(
                    0,
                    parent.width
                    - root.settings.controlCentreForgetDialogHorizontalInset * 2
                )
            )

            height:
                root.settings.controlCentreForgetDialogHeight

            anchors.centerIn: parent

            radius:
                root.settings.popupContentRadius(
                    root.sharedSurfaceRadius,
                    root.settings.controlCentrePadding,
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
                anchors.fill: parent

                anchors.margins:
                    root.settings.controlCentreForgetDialogContentInset

                spacing:
                    root.settings.controlCentreForgetDialogSpacing

                Text {
                    width: parent.width

                    height:
                        root.settings.controlCentreForgetDialogTitleHeight

                    text: "Forget network?"

                    color:
                        root.settings.popupColors.controlCentre.text

                    font.family:
                        root.settings.fontFamily

                    font.pixelSize:
                        root.settings.controlCentreForgetDialogTitleFontSize

                    font.weight: Font.Medium
                }

                Text {
                    width: parent.width

                    height:
                        root.settings.controlCentreForgetDialogMessageHeight

                    text:
                        root.network
                        ? `Remove "${root.network.name}" from saved networks?`
                        : ""

                    color:
                        root.settings.popupColors.controlCentre.secondaryText

                    font.family:
                        root.settings.fontFamily

                    font.pixelSize:
                        root.settings.controlCentreForgetDialogFontSize

                    wrapMode: Text.WordWrap
                }

                Text {
                    width: parent.width

                    height:
                        root.errorText.length > 0
                        ? root.settings.controlCentreForgetDialogErrorHeight
                        : 0

                    visible:
                        root.errorText.length > 0

                    text: root.errorText

                    color:
                        root.settings.popupColors.common.error

                    font.family:
                        root.settings.fontFamily

                    font.pixelSize:
                        root.settings.controlCentreForgetDialogErrorFontSize
                }

                // =================================
                // ACTION BUTTONS
                // =================================

                Row {
                    id: forgetActions

                    width: parent.width

                    height:
                        root.settings.controlCentreForgetDialogButtonHeight

                    spacing:
                        root.settings.controlCentreDetailsContentSpacing

                    Item {
                        width: Math.max(
                            0,
                            forgetActions.width
                            - cancelButton.width
                            - confirmButton.width
                            - forgetActions.spacing * 2
                        )

                        height: 1
                    }

                    Rectangle {
                        id: cancelButton

                        width:
                            root.settings.controlCentreForgetDialogButtonWidth

                        height:
                            root.settings.controlCentreForgetDialogButtonHeight

                        radius:
                            root.settings.capsuleRadius(width, height)

                        color:
                            root.settings.popupColors.controlCentre.elevated

                        Text {
                            anchors.centerIn: parent

                            text: "Cancel"

                            color:
                                root.settings.popupColors.controlCentre.text

                            font.family:
                                root.settings.fontFamily

                            font.pixelSize:
                                root.settings.controlCentreForgetDialogFontSize
                        }

                        TapHandler {
                            acceptedButtons: Qt.LeftButton

                            enabled: !root.closing

                            onTapped:
                                root.closeRequested()
                        }
                    }

                    Rectangle {
                        id: confirmButton

                        width:
                            root.settings.controlCentreForgetDialogButtonWidth

                        height:
                            root.settings.controlCentreForgetDialogButtonHeight

                        radius:
                            root.settings.capsuleRadius(width, height)

                        color:
                            root.settings.popupColors.controlCentre.accent

                        Text {
                            anchors.centerIn: parent

                            text: "Forget"

                            color:
                                root.settings.popupColors.common.onAccent

                            font.family:
                                root.settings.fontFamily

                            font.pixelSize:
                                root.settings.controlCentreForgetDialogFontSize

                            font.weight: Font.Medium
                        }

                        TapHandler {
                            acceptedButtons: Qt.LeftButton

                            enabled:
                                !root.closing
                                && root.network !== null

                            onTapped: {
                                const targetNetwork = root.network

                                if (!targetNetwork) {
                                    root.closeRequested()
                                    return
                                }

                                const removed =
                                    root.manager.removeSavedWifiNetwork(
                                        targetNetwork
                                    )

                                if (removed) {
                                    root.closeRequested()
                                } else {
                                    root.errorOccurred(
                                        "Unable to forget this network."
                                    )
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
