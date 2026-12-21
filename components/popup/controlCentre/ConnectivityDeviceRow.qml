import "../../layout"
import QtQuick
import Quickshell.Networking

Item {
    id: entry

    required property var modelData
    required property var controller

    width: parent.width

height:
    controller.settings.controlCentreDeviceRowHeight

                            // Saved Wi-Fi network or paired Bluetooth device
                            // that is not currently connected.
                            readonly property bool canForget:
                                !connected
                                && (controller.isWifi
                                    ? entry.modelData.known === true
                                    : entry.modelData.paired === true)

                            readonly property bool connected:
                                modelData.connected

                            readonly property bool changing:
                                controller.isWifi
                                ? modelData.stateChanging
                                : modelData.pairing

                            readonly property string actionLabel: {
                                if (controller.isWifi) {
                                    if (modelData.state === ConnectionState.Connecting)
                                        return "Connecting"

                                    if (modelData.state === ConnectionState.Disconnecting)
                                        return "Disconnecting"

                                    if (connected)
                                        return "Disconnect"

                                    return "Connect"
                                }

                                if (connected)
                                    return "Disconnect"

                                if (changing)
                                    return "Pairing"

                                return modelData.paired
                                    ? "Connect"
                                    : "Pair"
                            }

                            Connections {
                                target: controller.isWifi ? entry.modelData : null

                                function onConnectionFailed(reason) {
                                    if (controller.pendingWifiNetwork !== entry.modelData)
                                        return

                                    const wasSubmittingPassword =
                                        controller.wifiPasswordSubmitting

                                    controller.wifiPasswordSubmitting = false

                                    if (reason === ConnectionFailReason.NoSecrets) {
                                        controller.wifiPasswordDialogClosing = false
                                        controller.wifiPasswordDialogVisible = true

                                        controller.wifiPasswordError =
                                            wasSubmittingPassword
                                            ? "Incorrect password. Try again."
                                            : ""

                                        return
                                    }

                                    controller.failedWifiNetwork = entry.modelData
                                    controller.wifiFailureText = controller.wifiFailureLabel(reason)

                                    controller.closeWifiPasswordDialog()
                                }

                                function onConnectedChanged() {
                                    if (
                                        controller.pendingWifiNetwork === entry.modelData
                                        && entry.modelData.connected
                                    ) {
                                        controller.failedWifiNetwork = null
                                        controller.wifiFailureText = ""

                                        controller.closeWifiPasswordDialog()
                                    }
                                }
                            }

                            Rectangle {
                                anchors.fill: parent

                                radius:
                                    controller.settings.popupNestedInset

                                color:
                                    entry.connected
                                    ? controller.settings.popupColors.common.selected
                                    : "transparent"
                            }

                            Row {
                                anchors.fill: parent

                                anchors.leftMargin: 8
                                anchors.rightMargin: 8

                                spacing: 8

                                AdaptiveIcon {
                                    settings: controller.settings

                                    width: 18
                                    height: 18

                                    anchors.verticalCenter:
                                        parent.verticalCenter

                                    source:
                                        controller.settings.controlCentreAssetIconSource(
                                            controller.isWifi
                                            ? "wifi"
                                            : "device"
                                        )

                                    tintColor:
                                        controller.settings.popupColors.controlCentre.secondaryText
                                }

                                Column {
                                    width: {
                                        const actionWidth =
                                            entry.canForget
                                            ? 138
                                            : 76

                                        return Math.max(
                                            0,
                                            parent.width
                                                - 18
                                                - 18
                                                - actionWidth
                                                - parent.spacing * 3
                                        )
                                    }

                                    height: parent.height

                                    spacing: 0

                                    Text {
                                        textFormat: Text.PlainText
                                        width: parent.width
                                        height: 20

                                        text:
                                            entry.modelData.name
                                            || "Unknown device"

                                        color:
                                            controller.settings.popupColors.controlCentre.text

                                        font.family:
                                            controller.settings.fontFamily

                                        font.pixelSize: 11
                                        font.weight: Font.Medium

                                        verticalAlignment:
                                            Text.AlignVCenter

                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        textFormat: Text.PlainText
                                        width: parent.width
                                        height: 16

                                        text: {
                                            if (controller.isWifi)
                                                return controller.wifiNetworkStatus(entry.modelData)

                                            if (entry.connected)
                                                return "Connected"

                                            if (entry.modelData.pairing)
                                                return "Pairing..."

                                            if (entry.modelData.paired)
                                                return "Paired device"

                                            return "New device"
                                        }

                                        color:
                                            controller.isWifi
                                            && controller.failedWifiNetwork === entry.modelData
                                            ? controller.settings.popupColors.common.error
                                            : controller.settings.popupColors.controlCentre.secondaryText

                                        font.family:
                                            controller.settings.fontFamily

                                        font.pixelSize: 11

                                        verticalAlignment:
                                            Text.AlignVCenter

                                        elide: Text.ElideRight
                                    }
                                }

                                Row {
                                    id: wifiSignalIndicator

                                    visible: controller.isWifi

                                    width: 18
                                    height: 16

                                    spacing: 2

                                    anchors.verticalCenter:
                                        parent.verticalCenter

                                    Repeater {
                                        model: 4

                                        delegate: Rectangle {
                                            required property int index

                                            width: 3
                                            height: 4 + index * 3

                                            anchors.verticalCenter:
                                                parent.verticalCenter

                                            radius: 1.5

                                            color:
                                                index < Math.ceil(
                                                    Math.max(
                                                        0,
                                                        Math.min(
                                                            1,
                                                            entry.modelData.signalStrength
                                                        )
                                                    ) * 4
                                                )
                                                ? controller.settings.popupColors.controlCentre.accent
                                                : controller.settings.popupColors.controlCentre.outline
                                        }
                                    }
                                }

                                Row {
                                    id: networkActions

                                    width:
                                        entry.canForget
                                        ? 138
                                        : 76

                                    height: 26
                                    spacing: 4

                                    anchors.verticalCenter:
                                        parent.verticalCenter

                                    // CONNECT / DISCONNECT
                                    Rectangle {
                                        width: 76
                                        height: 26

                                        radius:
                                            controller.settings.capsuleRadius(width, height)

                                        color:
                                            entry.connected
                                            ? controller.settings.popupColors.common.hover
                                            : controller.settings.popupColors.common.accentContainer

                                        opacity: entry.changing ? 0.5 : 1

                                        Text {
                                            textFormat: Text.PlainText
                                            anchors.centerIn: parent

                                            text: entry.actionLabel

                                            color:
                                                entry.connected
                                                ? controller.settings.popupColors.controlCentre.text
                                                : controller.settings.popupColors.common.textOnAccentContainer

                                            font.family: controller.settings.fontFamily
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                        }

                                        TapHandler {
                                            enabled: !entry.changing
                                                && (
                                                    controller.isWifi
                                                    ? controller.manager.wifiEnabled
                                                    : controller.manager.bluetoothEnabled
                                                )

                                            onTapped: {
                                                const device = entry.modelData

                                                if (controller.isWifi) {
                                                    if (device.connected) {
                                                        controller.manager.disconnectWifi(device)
                                                    } else {

                                                        controller.failedWifiNetwork = null
                                                        controller.wifiFailureText = ""
                                                        controller.pendingWifiNetwork = device
                                                        controller.wifiPasswordDialogVisible = false
                                                        controller.wifiPasswordSubmitting = false
                                                        controller.wifiPasswordError = ""

                                                        controller.manager.connectWifi(device, "")
                                                    }
                                                } else {
                                                    if (device.connected) {
                                                        controller.manager.disconnectBluetooth(device)
                                                    } else if (device.paired) {
                                                        controller.manager.connectBluetooth(device)
                                                    } else {
                                                        controller.manager.pairBluetooth(device)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // FORGET
                                    Rectangle {
                                        visible: entry.canForget

                                        width: 58
                                        height: 26

                                        radius:
                                            controller.settings.capsuleRadius(width, height)

                                        color:
                                            controller.settings.popupColors.controlCentre.elevated

                                        Text {
                                            textFormat: Text.PlainText
                                            anchors.centerIn: parent

                                            text: "Forget"

                                            color:
                                                controller.settings.popupColors.controlCentre.text

                                            font.family: controller.settings.fontFamily
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                        }

                                        TapHandler {
                                            enabled: !entry.changing

                                            onTapped: {
                                                controller.openForgetDialog(entry.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        
}