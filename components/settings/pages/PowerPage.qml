import QtQuick
import ".."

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

    // Charge level.
    Item {
        visible: root.hasBattery

        width: parent.width
        height: 28

        Rectangle {
            id: track

            anchors.left: parent.left
            anchors.right: percentText.left
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter

            height: 8
            radius: 4

            color: root.settings.popupColors.common.surfaceContainerHigh

            Rectangle {
                width: track.width * root.percentage / 100
                height: parent.height
                radius: parent.radius

                color:
                    root.percentage <= 20
                    ? root.settings.popupColors.common.error
                    : root.settings.popupColors.common.accent
            }
        }

        Text {
            id: percentText

            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter

            textFormat: Text.PlainText
            text: root.percentage + " %"

            color: root.settings.popupColors.common.text

            font.family: root.settings.fontFamily
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Status"
        value: root.hasBattery ? root.powerManager.batteryStatus : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Time"
        value: root.hasBattery ? root.powerManager.batteryTimeText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Battery health"
        value: root.hasBattery ? root.powerManager.batteryHealthText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Energy"
        value: root.hasBattery ? root.powerManager.batteryEnergyText : ""
    }

    SettingsInfoRow {
        settings: root.settings
        visible: root.hasBattery

        label: "Power flow"
        value: root.hasBattery ? root.powerManager.batteryRateText : ""
    }

    SettingsSection {
        settings: root.settings
        heading: "Performance"
    }

    SettingsChoice {
        settings: root.settings
        visible: root.hasService && root.powerManager.activeMode !== "unknown"

        title: "Power mode"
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
