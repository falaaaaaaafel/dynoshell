import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth

Item {
    id: root

    required property var settings

    property string activeScanType: ""

    // Explicit device state for reliable QML notifications.
    property var wifiDevice: null
    property bool wifiAvailable: false

    property var bluetoothAdapter: null
    property bool bluetoothAvailable: false

    Component.onDestruction:
        stopActiveScan()

    // =================================
    // REACTIVE DEVICE MODELS
    // =================================

    ScriptModel {
        id: wifiDeviceModel

        values: Networking.devices.values.filter(
            device => device.type === DeviceType.Wifi
        )

        onValuesChanged: root.syncWifiDevice()
    }

    ScriptModel {
        id: wifiNetworkModel

        values: root.wifiDevice
            ? root.wifiDevice.networks.values
            : []
    }

    ScriptModel {
        id: bluetoothAdapterModel

        values: Bluetooth.adapters.values

        onValuesChanged: root.syncBluetoothAdapter()
    }

    // =================================
    // DEVICE STATE SYNCHRONIZATION
    // =================================

    function syncWifiDevice() {
        const devices = wifiDeviceModel.values

        const nextDevice = devices.find(
            device => device.type === DeviceType.Wifi
        ) ?? null

        wifiDevice = nextDevice
        wifiAvailable = nextDevice !== null
    }

    function syncBluetoothAdapter() {
        const adapters = bluetoothAdapterModel.values

        const nextAdapter =
            Bluetooth.defaultAdapter
            ?? adapters.find(
                adapter => adapter.adapterId === "hci0"
            )
            ?? adapters[0]
            ?? null

        bluetoothAdapter = nextAdapter
        bluetoothAvailable = nextAdapter !== null
    }

    width: 0
    height: 0
    visible: false

    // =================================
    // SCAN TIMEOUT
    // =================================

    Timer {
        id: scanTimeout

        interval:
            Math.max(
                1,
                root.settings.controlCentreScanTimeout
            )

        repeat: false

        onTriggered:
            root.stopActiveScan()
    }

    function stopActiveScan() {

        const scanType = activeScanType

        activeScanType = ""

        scanTimeout.stop()

        if (
            scanType === "wifi"
            && wifiDevice
        ) {
            wifiDevice.scannerEnabled = false
        }

        if (
            scanType === "bluetooth"
            && bluetoothAdapter
        ) {
            bluetoothAdapter.discovering = false
        }
    }

    // =================================
    // WI-FI
    // =================================

    readonly property bool wifiHardwareEnabled:
        Networking.wifiHardwareEnabled

    readonly property bool wifiEnabled:
        Networking.wifiEnabled

    readonly property bool wifiScanning:
        wifiDevice
        ? wifiDevice.scannerEnabled
        : false
    
    onWifiScanningChanged: {
        if (
            !wifiScanning
            && activeScanType === "wifi"
        ) {
            activeScanType = ""
            scanTimeout.stop()
        }
    }

    readonly property var wifiNetworks:
        wifiNetworkModel.values

    readonly property var connectedWifiNetwork: {
        return wifiNetworks.find(
            network => network.connected
        ) ?? null
    }

    function setWifiEnabled(enabled) {
        if (!wifiHardwareEnabled)
            return false

        if (!enabled)
            stopWifiScan()

        Networking.wifiEnabled = enabled
        return true
    }

    function startWifiScan() {

        if (
            !wifiAvailable
            || !wifiEnabled
            || !wifiDevice
        ) {
            return false
        }

        stopActiveScan()

        activeScanType = "wifi"

        wifiDevice.scannerEnabled = true

        scanTimeout.restart()

        return true
    }

    function stopWifiScan() {

        if (activeScanType === "wifi") {
            activeScanType = ""
            scanTimeout.stop()
        }

        if (wifiDevice)
            wifiDevice.scannerEnabled = false
    }

    function connectWifi(network, password) {
        if (!network || network.stateChanging)
            return false

        const psk = String(password || "")

        if (psk.length > 0)
            network.connectWithPsk(psk)
        else
            network.connect()

        return true
    }

    function disconnectWifi(network) {
        if (!network)
            return false

        network.disconnect()
        return true
    }

    function removeSavedWifiNetwork(network) {
        if (
            !network
            || !network.known
            || network.connected
            || network.stateChanging
        ) {
            return false
        }

        network.forget()
        return true
    }

    // =================================
    // BLUETOOTH
    // =================================

    readonly property bool bluetoothEnabled:
        bluetoothAdapter
        ? bluetoothAdapter.enabled
        : false

    readonly property bool bluetoothScanning:
        bluetoothAdapter
        ? bluetoothAdapter.discovering
        : false

    onBluetoothScanningChanged: {
        if (
            !bluetoothScanning
            && activeScanType === "bluetooth"
        ) {
            activeScanType = ""
            scanTimeout.stop()
        }
    }

    readonly property var bluetoothDevices:
        bluetoothAdapter
        ? bluetoothAdapter.devices.values
        : []

    readonly property var connectedBluetoothDevices:
        bluetoothDevices.filter(
            device => device.connected
        )

    function setBluetoothEnabled(enabled) {
        if (!bluetoothAvailable)
            return false

        if (!enabled)
            stopBluetoothScan()

        bluetoothAdapter.enabled = enabled
        return true
    }

    function startBluetoothScan() {
        if (
            !bluetoothAvailable
            || !bluetoothEnabled
            || !bluetoothAdapter
        ) {
            return false
        }

        stopActiveScan()

        activeScanType = "bluetooth"

        bluetoothAdapter.discovering = true

        scanTimeout.restart()

        return true
    }

    function stopBluetoothScan() {
        if (activeScanType === "bluetooth") {
            activeScanType = ""
            scanTimeout.stop()
        }

        if (bluetoothAdapter)
            bluetoothAdapter.discovering = false
    }

    function connectBluetooth(device) {
        if (!device || !bluetoothEnabled)
            return false

        device.connect()
        return true
    }

    function disconnectBluetooth(device) {
        if (!device)
            return false

        device.disconnect()
        return true
    }

    function pairBluetooth(device) {
        if (!device || !bluetoothEnabled)
            return false

        device.pair()
        return true
    }

    function forgetBluetooth(device) {
        if (
            !device
            || !device.paired
            || device.connected
            || device.pairing
        )
            return false

        device.forget()
        return true
    }

    // =================================
    // CONNECTIVITY DIAGNOSTICS
    // =================================

    Component.onCompleted: {
        syncWifiDevice()
        syncBluetoothAdapter()

        Qt.callLater(() => {
            const networkDevices =
                Networking.devices.values || []

            const bluetoothAdapters =
                Bluetooth.adapters.values || []

            console.log(
                "[Connectivity Audit] Network backend:",
                NetworkBackendType.toString(Networking.backend)
            )

            console.log(
                "[Connectivity Audit] Network device count:",
                networkDevices.length
            )

            for (const device of networkDevices) {
                console.log(
                    "[Connectivity Audit] Network:",
                    device.name,
                    "| Type:",
                    DeviceType.toString(device.type),
                    "| Connected:",
                    device.connected
                )
            }

            console.log(
                "[Connectivity Audit] Bluetooth adapter count:",
                bluetoothAdapters.length
            )

            console.log(
                "[Connectivity Audit] Default adapter:",
                Bluetooth.defaultAdapter
                    ? Bluetooth.defaultAdapter.adapterId
                    : "None"
            )

            for (const adapter of bluetoothAdapters) {
                console.log(
                    "[Connectivity Audit] Bluetooth:",
                    adapter.adapterId,
                    "| Name:",
                    adapter.name,
                    "| Enabled:",
                    adapter.enabled
                )
            }
        })
    }
}