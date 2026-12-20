import QtQuick
import ".."
import "../../data/NetworkSettings.js" as NetworkSettings

// Settings > VPN: the VPN and WireGuard connections that NetworkManager has
// saved. Connect, disconnect, start automatically, remove, and add a new one
// from a WireGuard (.conf) or OpenVPN (.ovpn) file. Everything goes through
// NetworkDetailsManager (nmcli); this page only shows it and asks it to act.
Column {
    id: root

    required property var settings

    // NetworkDetailsManager, or null when the window runs without it.
    property var detailsManager: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property bool hasService: root.detailsManager !== null
    readonly property bool unavailable: root.hasService && root.detailsManager.available === false

    // The rows are kept when only their state changes, so an open panel is
    // not thrown away by a refresh.
    property var vpnIds: []
    property string openUuid: ""
    property string confirmUuid: ""

    readonly property var vpns: root.hasService ? root.detailsManager.vpns : []

    function idsOf(list) {
        return list.map(v => v.uuid)
    }

    function syncIds() {
        const next = root.idsOf(root.vpns)

        if (next.length === root.vpnIds.length && next.every((id, i) => id === root.vpnIds[i]))
            return

        root.vpnIds = next

        if (root.openUuid !== "" && next.indexOf(root.openUuid) < 0)
            root.openUuid = ""
    }

    function vpnFor(uuid) {
        return root.vpns.find(v => v.uuid === uuid) || null
    }

    onVpnsChanged: root.syncIds()

    onOpenUuidChanged: {
        if (root.openUuid === "" && root.hasService)
            root.detailsManager.closeDetails()
    }

    Component.onCompleted: {
        root.syncIds()

        if (root.hasService)
            root.detailsManager.refresh()
    }

    Component.onDestruction: {
        if (root.hasService)
            root.detailsManager.closeDetails()
    }

    SettingsSection {
        settings: root.settings
        heading: "VPN connections"
        icon: "vpn"
        description: "Private tunnels that NetworkManager has saved."
    }

    Text {
        visible: !root.hasService || root.unavailable

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasService
            ? "VPN needs NetworkManager's nmcli program. Install NetworkManager and make sure it is running."
            : "VPN is not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Text {
        visible: root.hasService && !root.unavailable && root.vpnIds.length === 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "No VPN is saved yet. Import a file below to add one."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Column {
        width: parent.width
        visible: root.vpnIds.length > 0

        Repeater {
            model: root.vpnIds

            SettingsListRow {
                id: row

                required property string modelData

                readonly property var vpn: root.vpnFor(modelData)
                readonly property bool open: root.openUuid === modelData
                readonly property bool confirming: root.confirmUuid === modelData

                visible: vpn !== null
                settings: root.settings

                title: vpn !== null ? vpn.name : ""

                subtitle: confirming
                    ? "Remove this VPN? Its saved settings are deleted."
                    : vpn === null ? "" : NetworkSettings.vpnKindLabel(vpn.kind) + " · " + (vpn.active ? "Connected" : "Not connected")

                actions: confirming
                    ? [
                        { id: "deleteYes", label: "Remove VPN", danger: true },
                        { id: "deleteNo", label: "Keep" }
                      ]
                    : [
                        vpn !== null && vpn.active
                            ? { id: "disconnect", label: "Disconnect" }
                            : { id: "connect", label: "Connect", prominent: true },
                        { id: "details", label: open ? "Hide details" : "Details" },
                        { id: "delete", label: "Remove", danger: true }
                      ]

                onActionTriggered: actionId => {
                    if (actionId === "connect") {
                        root.detailsManager.connectTo(modelData)
                    } else if (actionId === "disconnect") {
                        root.detailsManager.disconnectFrom(modelData)
                    } else if (actionId === "details") {
                        if (open) {
                            root.openUuid = ""
                        } else {
                            root.openUuid = modelData
                            root.detailsManager.openDetails(modelData)
                        }
                    } else if (actionId === "delete") {
                        root.confirmUuid = modelData
                    } else if (actionId === "deleteNo") {
                        root.confirmUuid = ""
                    } else if (actionId === "deleteYes") {
                        root.confirmUuid = ""
                        root.detailsManager.forget(modelData)
                    }
                }

                Loader {
                    width: parent.width
                    active: row.open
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
        visible: root.hasService && !root.unavailable && root.openUuid === "" && root.detailsManager.status !== ""

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasService ? root.detailsManager.status : ""

        color: root.hasService && root.detailsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    // ---- import ---------------------------------------------------------------

    SettingsSection {
        settings: root.settings
        visible: root.hasService && !root.unavailable
        heading: "Add a VPN"
        icon: "import"
        description: "Import the file your VPN provider gave you."
    }

    property string importPath: ""
    property string importKind: "wireguard"

    SettingsTextField {
        settings: root.settings
        visible: root.hasService && !root.unavailable

        title: "Configuration file"
        icon: "file"
        description: "The full path of a WireGuard (.conf) or OpenVPN (.ovpn) file, for example /home/you/office.conf."
        placeholder: "/home/you/office.conf"
        maximumLength: 400

        value: root.importPath

        onValueEdited: nextValue => {
            root.importPath = nextValue
            root.importKind = NetworkSettings.vpnKindFromPath(nextValue)
        }
    }

    SettingsChoice {
        settings: root.settings
        visible: root.hasService && !root.unavailable

        title: "VPN type"
        icon: "vpn"
        options: [
            { value: "wireguard", label: "WireGuard" },
            { value: "openvpn", label: "OpenVPN" }
        ]

        value: root.importKind

        onValueEdited: nextValue => root.importKind = nextValue
    }

    SettingsButton {
        settings: root.settings
        visible: root.hasService && !root.unavailable

        label: "Import VPN"
        icon: "import"
        prominent: true
        enabled: root.hasService && !root.detailsManager.applying && NetworkSettings.vpnFileProblem(root.importPath) === ""

        onClicked: {
            root.forceActiveFocus()
            root.detailsManager.importVpn(root.importKind, root.importPath)
        }
    }

    Text {
        visible: root.hasService && !root.unavailable

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "WireGuard works with NetworkManager as it is. OpenVPN needs the NetworkManager OpenVPN plugin (often called networkmanager-openvpn). A VPN that needs a password asks for it in nm-connection-editor."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }
}
