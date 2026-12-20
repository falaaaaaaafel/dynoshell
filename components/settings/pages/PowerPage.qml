import QtQuick
import ".."
import "../../layout"

// Settings > Power: battery state and the system power mode. Everything comes
// from PowerManager (UPower and power-profiles-daemon through Quickshell).
Column {
    id: root

    required property var settings

    // PowerManager, or null when the window runs without it.
    property var powerManager: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property bool hasService: root.powerManager !== null
    readonly property bool hasBattery:
        root.hasService && root.powerManager.batteryAvailable === true
    readonly property int percentage:
        root.hasBattery ? Math.max(0, root.powerManager.batteryPercentage) : 0

    SettingsSection {
        settings: root.settings
        heading: "Battery"
        icon: "battery"
    }

    Text {
        visible: !root.hasBattery

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "No battery found. This is normal on a desktop computer."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    // Charge level, drawn like the battery on the Island.
    Item {
        visible: root.hasBattery

        width: parent.width
        height: 64

        BatteryIcon {
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter

            settings: root.settings

            height: 52

            percent: root.hasBattery ? root.percentage : -1
            charging: root.hasBattery && root.powerManager.batteryStatus === "Charging"
            lowPower: root.hasBattery && root.powerManager.activeMode === "eco"

            tintColor: root.settings.popupColors.common.text
        }
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Status"
        icon: "battery"
        value: root.hasBattery ? root.powerManager.batteryStatus : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Time"
        icon: "timer"
        value: root.hasBattery ? root.powerManager.batteryTimeText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Battery health"
        icon: "heart"
        value: root.hasBattery ? root.powerManager.batteryHealthText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Energy"
        icon: "bolt"
        value: root.hasBattery ? root.powerManager.batteryEnergyText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Power flow"
        icon: "bolt"
        value: root.hasBattery ? root.powerManager.batteryRateText : ""
    }

    SettingsSection {
        settings: root.settings
        heading: "Performance"
        icon: "speed"
    }

    SettingsChoice {
        settings: root.settings
        visible: root.hasService && root.powerManager.activeMode !== "unknown"

        title: "Power mode"
        icon: "power"
        options: root.hasService && root.powerManager.maxModeAvailable
            ? [
                { value: "eco", label: "Power saver" },
                { value: "lite", label: "Balanced" },
                { value: "max", label: "Performance" }
            ]
            : [
                { value: "eco", label: "Power saver" },
                { value: "lite", label: "Balanced" }
            ]

        value: root.hasService ? root.powerManager.activeMode : ""

        onValueEdited: nextValue =>
            root.powerManager.setMode(nextValue)
    }

    Text {
        visible: !root.hasService || root.powerManager.activeMode === "unknown"

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "The power mode is not available. It needs the power-profiles-daemon service."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }
}
