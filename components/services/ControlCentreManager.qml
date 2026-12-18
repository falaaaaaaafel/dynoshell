import QtQuick

QtObject {
    id: root

    // =================================
    // SERVICE REFERENCES
    // =================================

    required property var connectivityService
    required property var powerService
    required property var mediaService
    required property var systemActionsService

    required property var quickToggleService

    // =================================
    // SYSTEM ACTIONS
    // =================================

    readonly property bool systemActionBusy:
        systemActionsService.busy

    readonly property string systemActionError:
        systemActionsService.lastError

    signal systemActionFinished(
        string action,
        bool success,
        string message
    )

    signal systemActionDispatched(string action)

    function runSystemAction(action) {
        return systemActionsService.runAction(action)
    }

    function canRunSystemAction(action) {
        return systemActionsService
            .commandForAction(action)
            .length > 0
    }

    // =================================
    // SYSTEM ACTION CONNECTIONS
    // =================================

    // Explicitly assigned to a QtObject property.

    property var systemActionsConnections: Connections {

        target: root.systemActionsService

        function onActionFinished(action, success, message) {

            root.systemActionFinished(
                action,
                success,
                message
            )
        }

        function onActionDispatched(action) {

            root.systemActionDispatched(action)
        }
    }

    // =================================
    // WIFI
    // =================================

    readonly property bool wifiAvailable:
        connectivityService.wifiAvailable

    readonly property bool wifiEnabled:
        connectivityService.wifiEnabled

    readonly property string wifiStatus:
        connectivityService.wifiStatus

    readonly property bool wifiScanning:
        connectivityService.wifiScanning

    readonly property var wifiNetworks:
        connectivityService.wifiNetworks

    readonly property var connectedWifiNetwork:
        connectivityService.connectedWifiNetwork

    function toggleWifi() {
        return connectivityService.toggleWifi()
    }

    function setWifiEnabled(enabled) {
        return connectivityService.setWifiEnabled(enabled)
    }

    function scanWifi() {
        return connectivityService.startWifiScan()
    }

    function stopWifiScan() {
        connectivityService.stopWifiScan()
    }

    function connectWifi(network, password) {
        return connectivityService.connectWifi(
            network,
            password
        )
    }

    function disconnectWifi(network) {
        return connectivityService.disconnectWifi(network)
    }

    function removeSavedWifiNetwork(network) {
        return connectivityService.removeSavedWifiNetwork(network)
    }

    // =================================
    // BLUETOOTH
    // =================================

    readonly property bool bluetoothAvailable:
        connectivityService.bluetoothAvailable

    readonly property bool bluetoothEnabled:
        connectivityService.bluetoothEnabled

    readonly property string bluetoothStatus:
        connectivityService.bluetoothStatus

    readonly property bool bluetoothScanning:
        connectivityService.bluetoothScanning

    readonly property var bluetoothDevices:
        connectivityService.bluetoothDevices

    readonly property var connectedBluetoothDevices:
        connectivityService.connectedBluetoothDevices

    function toggleBluetooth() {
        return connectivityService.toggleBluetooth()
    }

    function setBluetoothEnabled(enabled) {
        return connectivityService.setBluetoothEnabled(enabled)
    }

    function scanBluetooth() {
        return connectivityService.startBluetoothScan()
    }

    function stopBluetoothScan() {
        connectivityService.stopBluetoothScan()
    }

    function connectBluetooth(device) {
        return connectivityService.connectBluetooth(device)
    }

    function disconnectBluetooth(device) {
        return connectivityService.disconnectBluetooth(device)
    }

    function pairBluetooth(device) {
        return connectivityService.pairBluetooth(device)
    }

    function forgetBluetooth(device) {
        return connectivityService.forgetBluetooth(device)
    }

    // =================================
    // POWER MANAGEMENT
    // =================================

    readonly property bool batteryAvailable:
        powerService.batteryAvailable

    readonly property int batteryPercentage:
        powerService.batteryPercentage

    readonly property string batteryStatus:
        powerService.batteryStatus

    readonly property string activePowerMode:
        powerService.activeMode

    readonly property bool maxModeAvailable:
        powerService.maxModeAvailable

    function setPowerMode(mode) {
        return powerService.setMode(mode)
    }

    // =================================
    // MEDIA MANAGEMENT
    // =================================

    readonly property bool mediaAvailable:
        mediaService.available

    readonly property string mediaTrackTitle:
        mediaService.trackTitle

    readonly property string mediaTrackArtist:
        mediaService.trackArtist

    readonly property string mediaTrackAlbum:
        mediaService.trackAlbum

    readonly property string mediaTrackArtUrl:
        mediaService.trackArtUrl

    readonly property bool mediaIsPlaying:
        mediaService.isPlaying

    readonly property bool mediaCanGoPrevious:
        mediaService.canGoPrevious

    readonly property bool mediaCanGoNext:
        mediaService.canGoNext

    readonly property bool mediaCanTogglePlaying:
        mediaService.canTogglePlaying

    readonly property real mediaPosition:
        mediaService.position

    readonly property real mediaLength:
        mediaService.length

    function previousTrack() {
        return mediaService.previous()
    }

    function toggleMediaPlayback() {
        return mediaService.togglePlayback()
    }

    function nextTrack() {
        return mediaService.next()
    }

    // =================================
    // QUICK TOGGLES
    // =================================

    readonly property bool quickToggleDndEnabled:
        quickToggleService.dndEnabled

    readonly property bool quickToggleDndBusy:
        quickToggleService.dndBusy

    readonly property bool quickToggleCaffeineEnabled:
        quickToggleService.caffeineEnabled

    readonly property bool quickToggleScreenshotBusy:
        quickToggleService.screenshotBusy

    readonly property bool quickToggleRecordingActive:
        quickToggleService.recordingActive

    readonly property int quickToggleRecordingCountdown: quickToggleService.recordingCountdown

    readonly property bool quickToggleRecordingBusy:
    quickToggleService.recordingBusy

    readonly property bool quickToggleRecordingMicEnabled:
        quickToggleService.recordingMicEnabled

    function toggleQuickDnd() {
        quickToggleService.toggleDnd()
    }

    function toggleQuickCaffeine() {
        quickToggleService.toggleCaffeine()
    }

    function captureQuickScreenshot() {
        quickToggleService.captureScreenshot()
    }

    function toggleQuickRecording() {
        quickToggleService.toggleRecording()
    }

    function setQuickToggleRecordingMicEnabled(enabled) {
        return quickToggleService.setRecordingMicEnabled(enabled)
    }

    function openQuickLocalSend() {
        quickToggleService.openLocalSend()
    }
}