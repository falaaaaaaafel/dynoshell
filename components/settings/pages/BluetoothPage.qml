import QtQuick
import ".."
import "../../data/ConnectivityModel.js" as Model

// Settings > Bluetooth: switch the adapter, scan, pair, connect, disconnect
// and forget devices. Everything goes through ConnectivityManager
// (Quickshell.Bluetooth, that is BlueZ).
Column {
    id: root

    required property var settings

    // ConnectivityManager, or null when the window runs without it.
    property var connectivityManager: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property bool hasService: root.connectivityManager !== null
    readonly property bool adapterPresent: root.hasService && root.connectivityManager.bluetoothAvailable === true
    readonly property bool radioOn: root.adapterPresent && root.connectivityManager.bluetoothEnabled === true
    readonly property bool scanning: root.adapterPresent && root.connectivityManager.bluetoothScanning === true

    readonly property var items: {
        if (!root.radioOn)
            return []

        return root.connectivityManager.bluetoothDevices.map(device => ({
            name: Model.deviceTitle(device.name, device.deviceName, device.address),
            state: Model.bluetoothState(
                root.connectivityManager.bluetoothStateWord(device),
                device.paired === true,
                device.pairing === true
            ),
            paired: device.paired === true,
            device: device,
            key: String(device.address || device.dbusPath || device.name || "")
        }))
    }

    readonly property var groups: Model.groupBluetooth(root.items)

    // Like the Wi-Fi page, the lists only change shape when the set of
    // devices changes, so a button the user is about to press does not move.
    property var connectedKeys: []
    property var pairedKeys: []
    property var nearbyKeys: []

    function keys(list) {
        return list.map(item => item.key)
    }

    function sameList(a, b) {
        return a.length === b.length && a.every((value, i) => value === b[i])
    }

    function syncKeys() {
        const connected = root.keys(root.groups.connected)
        const paired = root.keys(root.groups.paired)
        const nearby = root.keys(root.groups.nearby)

        if (!root.sameList(connected, root.connectedKeys)) root.connectedKeys = connected
        if (!root.sameList(paired, root.pairedKeys)) root.pairedKeys = paired
        if (!root.sameList(nearby, root.nearbyKeys)) root.nearbyKeys = nearby
    }

    function deviceFor(key) {
        const found = root.items.find(item => item.key === key)
        return found ? found.device : null
    }

    onGroupsChanged: root.syncKeys()

    function startScan() {
        if (root.radioOn && root.visible)
            root.connectivityManager.startBluetoothScan()
    }

    function stopScan() {
        if (root.hasService)
            root.connectivityManager.stopBluetoothScan()
    }

    onRadioOnChanged: root.startScan()
    onVisibleChanged: root.visible ? root.startScan() : root.stopScan()

    Component.onCompleted: {
        root.syncKeys()
        root.startScan()
    }

    Component.onDestruction: root.stopScan()

    SettingsSection {
        settings: root.settings
        heading: "Adapter"
        icon: "system"
    }

    Text {
        visible: !root.hasService || !root.adapterPresent

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasService
            ? "No Bluetooth adapter was found. Bluetooth also needs the bluetooth service (BlueZ) to be running."
            : "Bluetooth is not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    SettingsToggle {
        settings: root.settings
        visible: root.adapterPresent

        title: "Bluetooth"
        icon: "bluetooth"
        description: root.adapterPresent && root.connectivityManager.bluetoothAdapterName !== ""
            ? "Turn the adapter \"" + root.connectivityManager.bluetoothAdapterName + "\" on or off."
            : "Turn the adapter on or off."

        value: root.radioOn

        onValueEdited: nextValue =>
            root.connectivityManager.setBluetoothEnabled(nextValue)
    }

    SettingsToggle {
        settings: root.settings
        visible: root.radioOn

        title: "Visible to other devices"
        icon: "eye"
        description: "Lets nearby devices find this computer while you pair them."

        value: root.hasService && root.connectivityManager.bluetoothDiscoverable === true

        onValueEdited: nextValue =>
            root.connectivityManager.setBluetoothDiscoverable(nextValue)
    }

    SettingsButton {
        settings: root.settings
        visible: root.radioOn

        label: "Scan for devices"
        icon: "search"
        enabled: !root.scanning

        onClicked: root.startScan()
    }

    Text {
        visible: root.scanning

        width: parent.width
        textFormat: Text.PlainText
        text: "Looking for devices..."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }

    // ---- connected ---------------------------------------------------------

    SettingsSection {
        settings: root.settings
        visible: root.connectedKeys.length > 0
        heading: "Connected devices"
        icon: "check"
    }

    Column {
        width: parent.width
        visible: root.connectedKeys.length > 0

        Repeater {
            model: root.connectedKeys

            BluetoothDeviceRow {
                required property string modelData

                visible: device !== null
                settings: root.settings
                manager: root.connectivityManager
                device: root.deviceFor(modelData)
            }
        }
    }

    // ---- paired ------------------------------------------------------------

    SettingsSection {
        settings: root.settings
        visible: root.pairedKeys.length > 0
        heading: "Paired devices"
        icon: "shield"
        description: "Devices you have set up before."
    }

    Column {
        width: parent.width
        visible: root.pairedKeys.length > 0

        Repeater {
            model: root.pairedKeys

            BluetoothDeviceRow {
                required property string modelData

                visible: device !== null
                settings: root.settings
                manager: root.connectivityManager
                device: root.deviceFor(modelData)
            }
        }
    }

    // ---- nearby ------------------------------------------------------------

    SettingsSection {
        settings: root.settings
        visible: root.radioOn
        heading: "Nearby devices"
        icon: "search"
        description: "Pairing works for devices that need no PIN code."
    }

    Text {
        visible: root.radioOn && !root.scanning && root.nearbyKeys.length === 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "No new devices found. Put the device in pairing mode and press Scan for devices."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Column {
        width: parent.width
        visible: root.nearbyKeys.length > 0

        Repeater {
            model: root.nearbyKeys

            BluetoothDeviceRow {
                required property string modelData

                visible: device !== null
                settings: root.settings
                manager: root.connectivityManager
                device: root.deviceFor(modelData)
            }
        }
    }

    Text {
        visible: root.adapterPresent && !root.radioOn

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "Bluetooth is off. Turn it on to see devices."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }
}
