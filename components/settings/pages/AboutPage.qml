import QtQuick
import ".."

Column {
    id: root

    required property var settings
    property var capabilities: null
    property string appVersion: ""
    property string configDirectory: ""

    // SystemInfoManager, for the This computer tab (was the System Info page until R54).
    property var systemInfo: null

    width: parent ? parent.width : 400
    spacing: 12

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

    property bool infoRead: false
    function readInfo() {
        if (root.currentTab === "computer" && root.hasService && !root.infoRead) {
            root.infoRead = true
            root.systemInfo.refresh()
        }
    }
    onCurrentTabChanged: root.readInfo()
    Component.onCompleted: root.readInfo()

    readonly property var tabs: [{ id: "computer", label: "This computer" }, { id: "dynoshell", label: "DynoShell" }]
    property string currentTab: "computer"

    // This computer (was the System Info page until R54); read once when the tab opens.
    SettingsTabPane {
        tab: "computer"
        spacing: 4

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

    SettingsTabPane {
        tab: "dynoshell"
        spacing: 12

        PageStage {
            settings: root.settings
            mode: "about"
            label: root.appVersion !== "" ? "Version " + root.appVersion : ""
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            text: root.appVersion !== ""
                ? "DynoShell " + root.appVersion
                : "DynoShell"
            color: root.settings.popupColors.common.text
            font.pixelSize: root.settings.textSize(13)
            font.weight: root.settings.normalFontWeight
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            width: parent.width

            text: "A modular Quickshell desktop shell for Hyprland, built around a centralized geometry, appearance and motion system."

            color: root.settings.popupColors.common.secondaryText
            font.pixelSize: root.settings.textSize(11)
            font.weight: root.settings.normalFontWeight
            wrapMode: Text.WordWrap
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            text: "Preferences are stored in "
                + (root.configDirectory !== "" ? root.configDirectory : "~/.config/dynoshell")
                + "/settings.json."

            color: root.settings.popupColors.common.secondaryText
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
        }

        Text {
            textFormat: Text.PlainText
            font.family: root.settings.fontFamily
            visible: root.capabilities !== null && root.capabilities.ready

            text: root.capabilities && root.capabilities.missing.length === 0
                ? "All optional tools were found."
                : "Optional tools not found:"

            color: root.settings.popupColors.common.text
            font.pixelSize: root.settings.textSize(12)
            font.weight: root.settings.normalFontWeight
            topPadding: 6
        }

        Repeater {
            model: root.capabilities ? root.capabilities.missing : []

            delegate: Text {
                font.family: root.settings.fontFamily
                required property var modelData

                width: root.width

                text: modelData.name + " — " + modelData.feature

                color: root.settings.popupColors.common.secondaryText
                font.pixelSize: root.settings.textSize(10)
                font.weight: root.settings.normalFontWeight
                elide: Text.ElideRight
            }
        }
    }
}
