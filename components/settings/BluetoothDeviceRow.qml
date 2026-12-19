import QtQuick
import "../data/ConnectivityModel.js" as Model

// One Bluetooth device: name, state and the buttons that fit that state.
// Forgetting a paired device asks first, in the same row.
SettingsListRow {
    id: row

    required property var device
    required property var manager

    readonly property string connectionWord: manager.bluetoothStateWord(device)
    readonly property string rowState: Model.bluetoothState(connectionWord, device !== null && device.paired === true, device !== null && device.pairing === true)

    property bool confirmingForget: false

    readonly property var actionLabels: ({
        connect: "Connect",
        disconnect: "Disconnect",
        pair: "Pair",
        cancel: "Cancel",
        forget: "Forget"
    })

    title: device !== null ? Model.deviceTitle(device.name, device.deviceName, device.address) : ""

    subtitle: confirmingForget
        ? "Forget this device? You will have to pair it again."
        : Model.bluetoothStatusText(rowState, manager.bluetoothBattery(device))

    actions: confirmingForget
        ? [
            { id: "forgetYes", label: "Forget device", danger: true },
            { id: "forgetNo", label: "Keep" }
          ]
        : Model.bluetoothActions(rowState).map(id => ({
            id: id,
            label: actionLabels[id],
            danger: id === "forget",
            prominent: id === "pair" || (id === "connect")
          }))

    onActionTriggered: actionId => {
        if (actionId === "connect")
            manager.connectBluetooth(device)
        else if (actionId === "disconnect")
            manager.disconnectBluetooth(device)
        else if (actionId === "pair")
            manager.pairBluetooth(device)
        else if (actionId === "cancel")
            manager.cancelBluetoothPair(device)
        else if (actionId === "forget")
            confirmingForget = true
        else if (actionId === "forgetYes") {
            confirmingForget = false
            manager.forgetBluetooth(device)
        } else if (actionId === "forgetNo")
            confirmingForget = false
    }
}
