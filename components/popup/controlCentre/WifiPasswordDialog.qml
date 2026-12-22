
import QtQuick
import "../../animations"
import "../../animations/containers"
import ".."

FocusScope {
    id: root

    property bool active: visible

    focus: active

    onActiveChanged: {
        if (active) {
            passwordVisible = false

            Qt.callLater(() => {
                if (root.active)
                    passwordInput.forceActiveFocus()
            })
        }
    }   

    required property var settings

    property real sharedSurfaceRadius:
        settings.controlCentreRadius

    property string networkName: ""
    property string errorText: ""
    property bool submitting: false
    property bool passwordVisible: false

    property alias password: passwordInput.text

    signal cancelled()
    signal submitted(string password)
    signal closeAnimationFinished()

    // The Connect button and Enter in the password field (R67: Enter did nothing).
    function submit() {
        if (root.active && passwordInput.text.trim().length > 0 && !root.submitting)
            root.submitted(passwordInput.text)
    }

    // Dimmed background.
    SurfaceScrim {
        id: dimmedBackground

        z: 0

        color: root.settings.popupColors.common.scrim

        opacity: root.active ? 0.78 : 0

        Behavior on opacity {
            enabled: root.settings.motion.global.motionEnabled

            IslandTransitionAnimation {
                id: backdropFadeAnimation

                settings: root.settings
                channel: "dialog-fade"
            }
        }
    }

    // Dialog surface.
    MotionReveal {
        id: dialogReveal

        anchors.fill: parent

        z: 1

        settings: root.settings
        active: root.active
        profile: "dialog"

        externalTransitionRunning:
            backdropFadeAnimation.running

        onTransitionFinished: function(isActive) {
            if (!isActive)
                root.closeAnimationFinished()
        }

        Rectangle {
            id: dialog

        width: Math.min(
            340,
            Math.max(0, parent.width - 24)
        )

        height: 176

        anchors.centerIn: parent

        radius: root.settings.popupContentRadius(
            root.sharedSurfaceRadius,
            root.settings.controlCentrePadding,
            0,
            width,
            height
        )

        color: root.settings.surfaceContainerHighColor

        border.width:
            root.settings.surfaceOutlineEnabled
            ? root.settings.surfaceOutlineWidth
            : 0

        border.color:
            root.settings.popupColors.controlCentre.outline

        Column {
            anchors.fill: parent
            anchors.margins: 14

            spacing: 6

            // Title.
            Text {
                textFormat: Text.PlainText
                width: parent.width
                height: 18

                text: "Connect to Wi-Fi"

                color:
                    root.settings.popupColors.controlCentre.text

                font.family: root.settings.fontFamily
                font.pixelSize: 14
                font.weight: Font.Medium
            }

            // Network name.
            Text {
                textFormat: Text.PlainText
                width: parent.width
                height: 16

                text: root.networkName

                color:
                    root.settings.popupColors.controlCentre.secondaryText

                font.family: root.settings.fontFamily
                font.pixelSize: 11

                elide: Text.ElideRight
            }

            // Password input.
            Rectangle {
                width: parent.width
                height: 34

                radius:
                    root.settings.capsuleRadius(width, height)

                color: root.settings.popupColors.controlCentre.card

                border.width: 1

                border.color:
                    passwordInput.activeFocus
                    ? root.settings.popupColors.controlCentre.accent
                    : root.settings.popupColors.controlCentre.outline

                TextInput {
                    id: passwordInput

                    anchors.fill: parent

                    anchors.leftMargin: 10
                    anchors.rightMargin: 52

                    focus: root.active

                    activeFocusOnPress: true
                    selectByMouse: true
                    cursorVisible: activeFocus

                    echoMode:
                        root.passwordVisible
                        ? TextInput.Normal
                        : TextInput.Password

                    color:
                        root.settings.popupColors.controlCentre.text

                    selectionColor:
                        root.settings.popupColors.controlCentre.accent

                    selectedTextColor:
                        root.settings.popupColors.common.textOnAccent

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11

                    verticalAlignment:
                        TextInput.AlignVCenter

                    onTextChanged:
                        root.errorText = ""

                    onAccepted:
                        root.submit()
                }

                Text {
                    textFormat: Text.PlainText
                    anchors.fill: parent

                    anchors.leftMargin: 10

                    text: "Password"

                    visible:
                        passwordInput.text.length === 0

                    color:
                        root.settings.popupColors.controlCentre.secondaryText

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11

                    verticalAlignment:
                        Text.AlignVCenter
                }

                Rectangle {
                    width: 42
                    height: 24

                    anchors.right: parent.right
                    anchors.rightMargin: 5
                    anchors.verticalCenter: parent.verticalCenter

                    radius: root.settings.capsuleRadius(width, height)

                    color: "transparent"

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent

                        text:
                            root.passwordVisible
                            ? "Hide"
                            : "Show"

                        color:
                            root.settings.popupColors.controlCentre.accent

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    TapHandler {
                        acceptedButtons: Qt.LeftButton
                        enabled: root.active && !root.submitting

                        onTapped: {
                            root.passwordVisible = !root.passwordVisible
                            passwordInput.forceActiveFocus()
                        }
                    }
                }
            }

            // Connection error.
            Text {
                textFormat: Text.PlainText
                width: parent.width

                height:
                    root.errorText.length > 0
                    ? 14
                    : 0

                visible:
                    root.errorText.length > 0

                text: root.errorText

                color: root.settings.popupColors.common.error

                font.family: root.settings.fontFamily
                font.pixelSize: 11

                elide: Text.ElideRight
            }

            // Actions.
            Row {
                id: actions

                width: parent.width
                height: 28

                spacing: 8

                Item {
                    width: Math.max(
                        0,
                        actions.width
                            - cancelButton.width
                            - connectButton.width
                            - actions.spacing * 2
                    )

                    height: 1
                }

                // Cancel.
                Rectangle {
                    id: cancelButton

                    width: 70
                    height: 28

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
                        font.pixelSize: 11
                    }

                    TapHandler {
                        acceptedButtons: Qt.LeftButton
                        enabled: root.active && !root.submitting

                        onTapped:
                            root.cancelled()
                    }
                }

                // Connect.
                Rectangle {
                    id: connectButton

                    width: 82
                    height: 28

                    radius:
                        root.settings.capsuleRadius(width, height)

                    color:
                        root.settings.popupColors.controlCentre.accent

                    opacity:
                        passwordInput.text.length > 0
                        && !root.submitting
                        ? 1
                        : 0.45

                    Text {
                        textFormat: Text.PlainText
                        anchors.centerIn: parent

                        text:
                            root.submitting
                            ? "Connecting..."
                            : "Connect"

                        color:
                            root.settings.popupColors.common.textOnAccent

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                    }

                    TapHandler {
                        acceptedButtons: Qt.LeftButton

                        enabled:
                            root.active
                            && passwordInput.text.trim().length > 0
                            && !root.submitting

                        onTapped:
                            root.submit()
                    }
                }
            }
        }
    }
    }
}

