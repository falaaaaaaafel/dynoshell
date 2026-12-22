import QtQuick
import "../data/ToggleRequirements.js" as ToggleRequirements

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
    required property var levelsService

    // Optional: CapabilityManager. Without it every toggle counts as usable.
    property var capabilityService: null

    // Programs a quick toggle needs (ToggleRequirements.js); a toggle whose
    // program is missing is dimmed and inert.
    function toggleNote(toggleId) {
        if (!root.capabilityService)
            return ""

        return ToggleRequirements.note(toggleId, name => root.capabilityService.has(name))
    }

    // =================================
    // VOLUME AND BRIGHTNESS
    // =================================

    readonly property int volumeLevel: levelsService.volume
    readonly property bool volumeMuted: levelsService.muted
    readonly property bool volumeAvailable: levelsService.volumeAvailable
    readonly property int volumeOutput: levelsService.volumeOutput
    readonly property int brightnessLevel: levelsService.brightness
    readonly property bool brightnessAvailable: levelsService.brightnessAvailable

    function refreshLevels() {
        levelsService.refresh()
    }

    function setVolume(percent) {
        return levelsService.setVolume(percent)
    }

    function toggleMute() {
        return levelsService.toggleMute()
    }

    function setBrightness(percent) {
        return levelsService.setBrightness(percent)
    }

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

    readonly property bool wifiScanning:
        connectivityService.wifiScanning

    readonly property var wifiNetworks:
        connectivityService.wifiNetworks

    readonly property var connectedWifiNetwork:
        connectivityService.connectedWifiNetwork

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

    function forgetBluetooth(device) {
        return connectivityService.forgetBluetooth(device)
    }

    // =================================
    // BLUETOOTH
    // =================================

    readonly property bool bluetoothAvailable:
        connectivityService.bluetoothAvailable

    readonly property bool bluetoothEnabled:
        connectivityService.bluetoothEnabled

    readonly property bool bluetoothScanning:
        connectivityService.bluetoothScanning

    readonly property var bluetoothDevices:
        connectivityService.bluetoothDevices

    readonly property var connectedBluetoothDevices:
        connectivityService.connectedBluetoothDevices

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

    // =================================
    // POWER MANAGEMENT
    // =================================

    readonly property bool batteryAvailable:
        powerService.batteryAvailable

    readonly property int batteryPercentage:
        powerService.batteryPercentage

    readonly property string batteryStatus:
        powerService.batteryStatus

    readonly property bool maxModeAvailable:
        powerService.maxModeAvailable

    // =================================
    // MEDIA MANAGEMENT
    // =================================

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