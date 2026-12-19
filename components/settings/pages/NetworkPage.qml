import QtQuick
import ".."
import "../../data/ConnectivityModel.js" as Model

// Settings > Network: is the internet reachable, airplane mode, and the
// Ethernet cable. Wi-Fi and Bluetooth have their own pages.
Column {
    id: root

    required property var settings

    // ConnectivityManager, or null when the window runs without it.
    property var connectivityManager: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property bool hasService: root.connectivityManager !== null
    readonly property var wired: root.hasService ? root.connectivityManager.wiredDevices : []

    function wiredSubtitle(device) {
        const status = Model.wiredStatusText(
            root.connectivityManager.connectionWord(device.state),
            device.hasLink === undefined ? undefined : device.hasLink === true
        )
        const speed = Model.linkSpeedText(device.linkSpeed)

        return speed !== "" ? status + " · " + speed : status
    }

    function wiredActions(device) {
        const word = root.connectivityManager.connectionWord(device.state)

        if (word === "connected")
            return [{ id: "disconnect", label: "Disconnect" }]

        if (word === "disconnected" && device.hasLink !== false)
            return [{ id: "connect", label: "Connect", prominent: true }]

        return []
    }

    SettingsSection {
        settings: root.settings
        heading: "Internet"
    }

    Text {
        visible: !root.hasService

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "Network information is not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Internet status"
        value: root.hasService ? Model.internetText(root.connectivityManager.internetState) : ""
    }

    SettingsButton {
        settings: root.settings
        visible: root.hasService && root.connectivityManager.canCheckInternet === true

        label: "Check again"

        onClicked: root.connectivityManager.checkInternet()
    }

    SettingsToggle {
        settings: root.settings
        visible: root.hasService

        title: "Airplane mode"
        description: "Turns Wi-Fi and Bluetooth off. Turning it off switches them both back on."

        value: root.hasService && root.connectivityManager.airplaneMode === true

        onValueEdited: nextValue =>
            root.connectivityManager.setAirplaneMode(nextValue)
    }

    SettingsSection {
        settings: root.settings
        visible: root.hasService
        heading: "Cable"
    }

    Text {
        visible: root.hasService && root.wired.length === 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "No Ethernet adapter was found."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Column {
        width: parent.width
        visible: root.wired.length > 0

        Repeater {
            model: root.wired

            SettingsListRow {
                required property var modelData

                settings: root.settings

                title: String(modelData.name || "Ethernet")
                subtitle: root.wiredSubtitle(modelData)
                actions: root.wiredActions(modelData)

                onActionTriggered: actionId => {
                    if (actionId === "connect")
                        root.connectivityManager.connectWired(modelData)
                    else if (actionId === "disconnect")
                        root.connectivityManager.disconnectWired(modelData)
                }
            }
        }
    }

    Text {
        width: parent.width

        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "Wi-Fi and Bluetooth have their own pages in the Connections group."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }
}
