import QtQuick
import ".."

// Settings > System Info: what this computer is. The values come from
// SystemInfoManager (one short shell snapshot, read when the page opens).
Column {
    id: root

    required property var settings

    // SystemInfoManager, or null when the window runs without it.
    property var systemInfo: null

    width: parent ? parent.width : 400
    spacing: 4

    readonly property bool hasService: root.systemInfo !== null
    readonly property var info: root.hasService && root.systemInfo.info ? root.systemInfo.info : ({})

    function field(name) {
        const value = root.info[name]
        return value === undefined || value === "Unavailable" ? "" : String(value)
    }

    function joined(first, second, glue) {
        const a = root.field(first)
        const b = root.field(second)

        if (a === "")
            return ""

        return b === "" ? a : a + glue + b
    }

    // Read the snapshot once when the page opens.
    Component.onCompleted: if (root.hasService) root.systemInfo.refresh()

    PageStage {
        settings: root.settings
        mode: "system"
    }

    SettingsSection {
        settings: root.settings
        heading: "This computer"
        icon: "system"
    }

    Text {
        visible: !root.hasService

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "System information is not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
    }

    Text {
        visible: root.hasService && root.systemInfo.errorMessage !== ""

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasService ? root.systemInfo.errorMessage : ""

        color: root.settings.popupColors.common.error

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Device name"
        icon: "system"
        value: root.field("hostname")
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Operating system"
        icon: "logo"
        value: root.field("os")
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Kernel"
        icon: "layers"
        value: root.field("kernel")
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Session"
        icon: "user"
        value: root.joined("session", "session_type", " on ")
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Processor"
        icon: "cpu"
        value: root.field("cpu") === ""
            ? ""
            : root.field("cpu") + (root.field("cpu_threads") !== "" ? " (" + root.field("cpu_threads") + " threads)" : "")
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Graphics"
        icon: "display"
        value: root.field("gpu")
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Memory"
        icon: "memory"
        value: root.hasService ? root.systemInfo.memoryText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Storage"
        icon: "storage"
        value: root.hasService ? root.systemInfo.diskText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasService

        label: "Uptime"
        icon: "clock"
        value: root.hasService ? root.systemInfo.uptimeText : ""
    }

    Item {
        width: 1
        height: 10
    }

    SettingsButton {
        settings: root.settings
        visible: root.hasService

        label: root.hasService && root.systemInfo.loading ? "Reading..." : "Refresh"
        enabled: root.hasService && !root.systemInfo.loading

        onClicked: root.systemInfo.refresh()
    }
}
