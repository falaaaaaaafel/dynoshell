
import QtQuick
import Quickshell.Networking
import "ConnectivityUtils.js" as ConnectivityUtils

Item {
    id: root

    required property var settings
    required property var manager

    readonly property var connectionStates: ({
    Connecting: ConnectionState.Connecting,
    Disconnecting: ConnectionState.Disconnecting,
    Connected: ConnectionState.Connected
    })

    readonly property var wifiSecurityTypes: ({
        Open: WifiSecurityType.Open,
        WpaPsk: WifiSecurityType.WpaPsk,
        Wpa2Psk: WifiSecurityType.Wpa2Psk,
        Sae: WifiSecurityType.Sae,
        WpaEap: WifiSecurityType.WpaEap,
        Wpa2Eap: WifiSecurityType.Wpa2Eap,
        Wpa3SuiteB192: WifiSecurityType.Wpa3SuiteB192,
        Owe: WifiSecurityType.Owe,
        StaticWep: WifiSecurityType.StaticWep,
        DynamicWep: WifiSecurityType.DynamicWep,
        Leap: WifiSecurityType.Leap
    })

    readonly property var wifiFailureReasons: ({
        WifiAuthTimeout: ConnectionFailReason.WifiAuthTimeout,
        WifiClientDisconnected: ConnectionFailReason.WifiClientDisconnected,
        WifiClientFailed: ConnectionFailReason.WifiClientFailed,
        WifiNetworkLost: ConnectionFailReason.WifiNetworkLost
    })

    onSectionChanged: {

        if (section !== "wifi")
            manager.stopWifiScan()

        if (section !== "bluetooth")
            manager.stopBluetoothScan()
    }

    property real sharedSurfaceRadius:
        settings.controlCentreRadius

    property string section: "wifi"
    property bool active: false
    property var pendingWifiNetwork: null
    property bool wifiPasswordDialogVisible: false
    property bool wifiPasswordDialogClosing: false
    property var pendingForgetNetwork: null
    property bool forgetDialogClosing: false

    // A dialog owns interaction while visible
    // or while its closing animation is running.
    readonly property bool modalDialogOpen:
        wifiPasswordDialogVisible
        || wifiPasswordDialogClosing
        || pendingForgetNetwork !== null
        || forgetDialogClosing

    property string forgetError: ""
    property bool wifiPasswordSubmitting: false
    property string wifiPasswordError: ""
    property var failedWifiNetwork: null
    property string wifiFailureText: ""

    function openForgetDialog(network) {
    forgetError = ""
    forgetDialogClosing = false
    pendingForgetNetwork = network
    }


    function closeForgetDialog() {
        if (
            forgetDialogClosing
            || pendingForgetNetwork === null
        )
            return

        forgetDialogClosing = true
    }


    function finishForgetDialogClose() {
        forgetDialogClosing = false
        pendingForgetNetwork = null
        forgetError = ""
    }
    
    function closeWifiPasswordDialog() {

    if (wifiPasswordDialogClosing)
        return

    if (!wifiPasswordDialogVisible) {
        finishWifiPasswordDialogClose()
        return
    }

    // Start closing animation.
    wifiPasswordDialogVisible = false
    wifiPasswordDialogClosing = true
    }


    function finishWifiPasswordDialogClose() {

        wifiPasswordDialogClosing = false

        wifiPasswordSubmitting = false
        wifiPasswordError = ""

        pendingWifiNetwork = null

        wifiPasswordDialog.password = ""
    }

    function wifiNetworkStatus(network) {

        return ConnectivityUtils.wifiNetworkStatus(
            network,
            connectionStates,
            wifiSecurityTypes,
            failedWifiNetwork,
            wifiFailureText
        )
    }

    function wifiFailureLabel(reason) {
        return ConnectivityUtils.wifiFailureLabel(
            reason,
            wifiFailureReasons
        )
    }

    onActiveChanged: {

        if (active)
            return

        // Stop background scanning.
        manager.stopWifiScan()
        manager.stopBluetoothScan()

        // Reset Wi-Fi password dialog.
        wifiPasswordDialogVisible = false
        wifiPasswordDialogClosing = false
        wifiPasswordSubmitting = false
        wifiPasswordError = ""

        pendingWifiNetwork = null

        wifiPasswordDialog.password = ""
        wifiPasswordDialog.passwordVisible = false

        // Reset Forget confirmation.
        pendingForgetNetwork = null
        forgetDialogClosing = false
        forgetError = ""
    }

    Component.onDestruction: {
        manager.stopWifiScan()
        manager.stopBluetoothScan()
    }

    readonly property bool isWifi:
        section === "wifi"

    readonly property var sortedWifiNetworks:
        ConnectivityUtils.sortWifiNetworks(
            manager.wifiNetworks
        )

    readonly property var sortedBluetoothDevices:
        ConnectivityUtils.sortBluetoothDevices(
            manager.bluetoothDevices
        )
    
    readonly property var entries:
        isWifi
        ? sortedWifiNetworks
        : sortedBluetoothDevices

    readonly property string sectionTitle:
        isWifi ? "Wi-Fi" : "Bluetooth"

    // =================================
    // SURFACE
    // =================================

    Rectangle {
        anchors.fill: parent

        radius: root.settings.popupContentRadius(
            root.sharedSurfaceRadius,
            root.settings.controlCentrePadding,
            0,
            width,
            height
        )

        color: root.settings.idleColors.surfaceColor

        antialiasing: true

        // =================================
        // CONTENT
        // =================================

        Column {
            id: content

            anchors.fill: parent

            enabled: !root.modalDialogOpen

            anchors.margins:
                root.settings.controlCentrePadding

            spacing:
            root.settings.controlCentreDetailsContentSpacing

            // =================================
            // HEADER
            // =================================

            ConnectivityHeader {
                id: header

                width: parent.width

                height:
                    root.settings.controlCentreDetailsHeaderHeight

                settings: root.settings

                title: root.sectionTitle
            }
            // =================================
            // RADIO CONTROLS
            // =================================

            ConnectivityActions {
                id: actions

                width: parent.width

                height:
                    root.settings.controlCentreDetailsActionsHeight

                settings: root.settings
                manager: root.manager

                isWifi: root.isWifi
            }

            // =================================
            // DEVICE / NETWORK LIST
            // =================================

            ConnectivityDeviceList {
                id: deviceList

                width: parent.width

                height: Math.min(
                    implicitHeight,
                    Math.max(
                        0,
                        parent.height
                            - header.height
                            - actions.height
                            - content.spacing * 2
                    )
                )

                settings: root.settings
                controller: root

                entries: root.entries
                isWifi: root.isWifi
            }
        }    

        WifiPasswordDialog {
            id: wifiPasswordDialog

            anchors.fill: parent
            z: 10

            visible:
                (
                    root.isWifi
                    && root.wifiPasswordDialogVisible
                )
                || root.wifiPasswordDialogClosing

            active: root.wifiPasswordDialogVisible

            settings: root.settings
            sharedSurfaceRadius: root.sharedSurfaceRadius

            networkName:
                root.pendingWifiNetwork
                ? root.pendingWifiNetwork.name
                : ""

            errorText: root.wifiPasswordError
            submitting: root.wifiPasswordSubmitting

            onCancelled:
                root.closeWifiPasswordDialog()

            onCloseAnimationFinished: {
                if (root.wifiPasswordDialogClosing)
                    root.finishWifiPasswordDialogClose()
            }

            onSubmitted: function(password) {
                if (!root.pendingWifiNetwork) {
                    root.closeWifiPasswordDialog()
                    return
                }

                root.wifiPasswordError = ""
                root.wifiPasswordSubmitting = true

                const started = root.manager.connectWifi(
                    root.pendingWifiNetwork,
                    password
                )

                if (!started) {
                    root.wifiPasswordSubmitting = false
                    root.wifiPasswordError =
                        "Unable to start connection."
                }
            }
        }    

        // =================================
        // FORGET WIFI CONFIRMATION
        // =================================


        ConnectivityForgetDialog {
            id: forgetDialog

            anchors.fill: parent

            settings: root.settings
            manager: root.manager

            network:
                root.pendingForgetNetwork

            sharedSurfaceRadius:
                root.sharedSurfaceRadius

            closing:
                root.forgetDialogClosing

            errorText:
                root.forgetError

            onCloseRequested:
                root.closeForgetDialog()

            onCloseAnimationFinished: {
                if (root.forgetDialogClosing)
                    root.finishForgetDialogClose()
            }

            onErrorOccurred: function(message) {
                root.forgetError = message
            }
        }
    }
}
