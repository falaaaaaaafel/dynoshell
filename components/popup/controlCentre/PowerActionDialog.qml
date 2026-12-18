
import QtQuick
import "../../animations"
import "../../animations/containers"

Item {
    id: root

    required property var settings
    required property real sharedSurfaceRadius

    required property string action
    required property bool open
    required property bool closing
    required property bool busy
    required property string errorText

    signal confirmRequested()
    signal cancelRequested()
    signal closeAnimationFinished()

    visible: root.open || root.closing
    z: 50

    // =================================
    // ACTION TEXT
    // =================================

    readonly property var actionCopy: {
        const copy = root.settings.controlCentrePowerDialogCopy

        return copy[root.action] || copy.fallback
    }

    readonly property string actionTitle:
        actionCopy.title

    readonly property string actionMessage:
        actionCopy.message

    readonly property string confirmLabel:
        actionCopy.confirm

    readonly property color confirmColor: {
        switch (action) {
        case "shutdown":
            return settings.popupColors.common.error

        case "reboot":
            return settings.popupColors.common.warning

        default:
            return settings.popupColors.controlCentre.accent
        }
    }

    readonly property color confirmForeground: {
        switch (action) {
        case "shutdown":
            return settings.popupColors.common.textOnError

        case "reboot":
            return settings.popupColors.common.textOnWarning

        default:
            return settings.popupColors.common.textOnAccent
        }
    }

    // =================================
    // BACKDROP
    // =================================

    Rectangle {
        id: backdrop

        anchors.fill: parent
        z: 0

        color:
            root.settings.popupColors.common.scrim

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
            enabled: !root.busy

            onTapped:
                root.cancelRequested()
        }
    }

    // =================================
    // DIALOG REVEAL
    // =================================

    MotionReveal {
        id: dialogReveal

        anchors.fill: parent
        z: 1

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

            height: dialogContent.implicitHeight + root.settings.controlCentrePowerDialogContentInset * 2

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

                    text: root.actionTitle

                    color:
                        root.settings.popupColors.controlCentre.text

                    font.family: root.settings.fontFamily

                    font.pixelSize:
                        root.settings.controlCentrePowerDialogTitleFontSize

                    font.weight: Font.Medium
                }

                Text {
                    textFormat: Text.PlainText
                    width: parent.width

                    text: root.actionMessage

                    color:
                        root.settings.popupColors.controlCentre.secondaryText

                    font.family: root.settings.fontFamily

                    font.pixelSize:
                        root.settings.controlCentrePowerDialogFontSize

                    wrapMode: Text.WordWrap
                }

                Text {
                    textFormat: Text.PlainText
                    width: parent.width
                    
                    visible: root.errorText.length > 0

                    text: root.errorText

                    color:
                        root.settings.popupColors.common.error

                    font.family: root.settings.fontFamily

                    font.pixelSize:
                        root.settings.controlCentrePowerDialogFontSize

                    wrapMode: Text.WordWrap
                }

                // =================================
                // BUTTONS
                // =================================

                Row {
                    width: parent.width

                    height:
                        root.settings.controlCentrePowerDialogButtonHeight

                    spacing:
                        root.settings.controlCentrePowerDialogSpacing

                    Item {
                        width: Math.max(
                            0,
                            parent.width
                                - cancelButton.width
                                - confirmButton.width
                                - parent.spacing * 2
                        )

                        height: 1
                    }

                    Rectangle {
                        id: cancelButton

                        width:
                            root.settings.controlCentrePowerDialogButtonWidth

                        height: parent.height

                        radius:
                            root.settings.capsuleRadius(width, height)

                        color:
                            root.settings.popupColors.controlCentre.card

                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent

                            text: "Cancel"

                            color:
                                root.settings.popupColors.controlCentre.text

                            font.family: root.settings.fontFamily

                            font.pixelSize:
                                root.settings.controlCentrePowerDialogFontSize
                        }

                        TapHandler {
                            enabled: !root.busy
                            acceptedButtons: Qt.LeftButton

                            onTapped:
                                root.cancelRequested()
                        }
                    }

                    Rectangle {
                        id: confirmButton

                        width:
                            root.settings.controlCentrePowerDialogButtonWidth

                        height: parent.height

                        radius:
                            root.settings.capsuleRadius(width, height)

                        color:
                            root.busy
                            ? root.settings.popupColors.controlCentre.card
                            : root.confirmColor

                        Text {
                            textFormat: Text.PlainText
                            anchors.centerIn: parent

                            text:
                                root.busy
                                ? "Working..."
                                : root.confirmLabel

                            color:
                                root.busy
                                ? root.settings.popupColors.controlCentre.text
                                : root.confirmForeground

                            font.family: root.settings.fontFamily

                            font.pixelSize:
                                root.settings.controlCentrePowerDialogFontSize

                            font.weight: Font.Medium
                        }

                        TapHandler {
                            enabled: !root.busy
                            acceptedButtons: Qt.LeftButton

                            onTapped:
                                root.confirmRequested()
                        }
                    }
                }
            }
        }
    }
}
