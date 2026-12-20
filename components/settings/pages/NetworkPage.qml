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

    // NetworkDetailsManager (nmcli), or null: the Details button is then not offered.
    property var detailsManager: null
    property string openWired: ""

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
        const list = []

        if (word === "connected")
            list.push({ id: "disconnect", label: "Disconnect" })
        else if (word === "disconnected" && device.hasLink !== false)
            list.push({ id: "connect", label: "Connect", prominent: true })

        if (root.detailsManager !== null)
            list.push({ id: "details", label: root.openWired === String(device.name) ? "Hide details" : "Details" })

        return list
    }

    function toggleWiredDetails(device) {
        const name = String(device.name)

        if (root.openWired === name) {
            root.openWired = ""
            root.detailsManager.closeDetails()
            return
        }

        root.openWired = name

        const open = () => root.detailsManager.openDetails(root.detailsManager.uuidFor("ethernet", "", name))

        if (root.detailsManager.uuidFor("ethernet", "", name) !== "")
            open()
        else
            root.detailsManager.refresh(open)
    }

    Component.onCompleted: {
        if (root.detailsManager !== null)
            root.detailsManager.refresh()
    }

    Component.onDestruction: {
        if (root.detailsManager !== null)
            root.detailsManager.closeDetails()
    }

    SettingsSection {
        settings: root.settings
        heading: "Internet"
        icon: "network"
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
        icon: "network"
        value: root.hasService ? Model.internetText(root.connectivityManager.internetState) : ""
    }

    SettingsButton {
        settings: root.settings
        visible: root.hasService && root.connectivityManager.canCheckInternet === true

        label: "Check again"
        icon: "repeat"

        onClicked: root.connectivityManager.checkInternet()
    }

    SettingsToggle {
        settings: root.settings
        visible: root.hasService

        title: "Airplane mode"
        icon: "plane"
        description: "Turns Wi-Fi and Bluetooth off. Turning it off switches them both back on."

        value: root.hasService && root.connectivityManager.airplaneMode === true

        onValueEdited: nextValue =>
            root.connectivityManager.setAirplaneMode(nextValue)
    }

    SettingsSection {
        settings: root.settings
        visible: root.hasService
        heading: "Cable"
        icon: "cable"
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

                // Open details follow the cable: read again once it is
                // connected or disconnected (not while a change is applied;
                // the manager reads them again itself then).
                readonly property string word: root.connectivityManager.connectionWord(modelData.state)

                onWordChanged: {
                    if (root.openWired === String(modelData.name) && root.detailsManager !== null
                        && !root.detailsManager.applying && (word === "connected" || word === "disconnected"))
                        root.detailsManager.reloadDetails()
                }

                settings: root.settings

                title: String(modelData.name || "Ethernet")
                subtitle: root.wiredSubtitle(modelData)
                actions: root.wiredActions(modelData)

                onActionTriggered: actionId => {
                    if (actionId === "connect")
                        root.connectivityManager.connectWired(modelData)
                    else if (actionId === "disconnect")
                        root.connectivityManager.disconnectWired(modelData)
                    else if (actionId === "details")
                        root.toggleWiredDetails(modelData)
                }

                Loader {
                    width: parent.width
                    active: root.detailsManager !== null && root.openWired === String(modelData.name)
                    // A Loader keeps its last height when switched off; hidden, the
                    // column leaves no gap where it was.
                    visible: active

                    sourceComponent: ConnectionDetails {
                        settings: root.settings
                        manager: root.detailsManager
                    }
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
