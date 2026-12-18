import Quickshell
import Quickshell.Services.UPower
import QtQuick
import "../layout"

Item {
    id: root

    required property var settings
    required property var timeSource
    required property var inputManager

    // Currently active popup module.
    property string activeModuleId: ""

    // Mini media player (IdleTransientManager); hidden when absent.
    property bool mediaPresent: false
    property bool mediaPlaying: false
    property url mediaArtUrl: ""

    signal moduleRequested(string moduleId)

    // =================================
    // BATTERY INFORMATION
    // =================================

    // Physical battery fallback.
    readonly property var physicalBattery: {
        const devices = UPower.devices.values

        return devices.find(device =>
            device
            && device.isLaptopBattery
            && device.isPresent
            && device.ready
        ) ?? null
    }

    // Prefer UPower's aggregate display device.
    readonly property var battery: {
        const display = UPower.displayDevice

        if (display && display.ready)
            return display

        return physicalBattery
    }

    readonly property bool batteryAvailable:
        battery !== null
        && battery !== undefined
        && battery.ready

    // Normalize battery percentage.
    function normalizeBatteryPercentage(value) {
        const raw = Number(value)

        if (!Number.isFinite(raw) || raw < 0)
            return -1

        const percentage = raw <= 1
            ? raw * 100
            : raw

        return Math.max(
            0,
            Math.min(100, Math.round(percentage))
        )
    }

    readonly property int batteryPercentage:
        batteryAvailable
        ? normalizeBatteryPercentage(battery.percentage)
        : -1

    readonly property bool batteryCharging:
        batteryAvailable
        && battery.state === UPowerDeviceState.Charging

    // =================================
    // MODULE DIMENSIONS
    // =================================

    implicitWidth:
        moduleRow.implicitWidth
        + settings.moduleHorizontalPadding * 2

    implicitHeight: settings.moduleHeight

    width: implicitWidth
    height: implicitHeight

    Row {
        id: moduleRow

        // Keep the natural width of all modules.
        width: implicitWidth
        height: parent.height

        // Always center the same-width module group.
        x: (parent.width - width) / 2
        y: 0

        // Never distribute extra surface width into gaps.
        spacing: root.settings.moduleSpacing

        // OS logo opens System Information.
        ModuleButton {
            
            id: systemInfoButton

            tintIcon: true

            settings: root.settings

            moduleId: "system-info"
            active: root.activeModuleId === "system-info"

            imageSource: root.settings.useOsLogoForSystemButton
                         ? root.settings.resolvedOsLogoSource
                         : root.settings.systemInfoIconSource

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        // Clock and date open Calendar & Clock.
        ClockDate {

            id: clockDateButton

            settings: root.settings
            timeSource: root.timeSource

            active: root.activeModuleId === "calendar-clock"

            onActivated:
                root.moduleRequested("calendar-clock")
        }

        //weather    
        ModuleButton {

            id: weatherButton

            settings: root.settings

            moduleId: "weather"
            imageSource: root.settings.weatherIconSource

            active: root.activeModuleId === "weather"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        //battery
        ModuleButton {

            id: batteryButton

            settings: root.settings

            moduleId: "power-management"

            // iOS-style glyph with the percentage inside; no text label.
            iconSlotWidth: Math.round(glyphHeight * 2.15)

            iconContent: Component {
                BatteryIcon {
                    anchors.centerIn: parent

                    settings: root.settings

                    height: batteryButton.glyphHeight

                    percent: root.batteryPercentage
                    charging: root.batteryCharging
                    tintColor: batteryButton.iconColor
                }
            }

            active: root.activeModuleId === "power-management"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        // Input & Keyboard
        KeyboardIndicator {

            id: keyboardButton

            settings: root.settings
            inputManager: root.inputManager

            active: root.activeModuleId === "input-keyboard"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        // Mini media player (cover + waveform); takes no room without a track.
        MediaPill {

            id: mediaPill

            settings: root.settings

            present: root.mediaPresent
            playing: root.mediaPlaying
            artUrl: root.mediaArtUrl

            active: root.activeModuleId === "control-centre"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

        // Control Centre
        ModuleButton {

            id: controlCentreButton

            settings: root.settings

            moduleId: "control-centre"
            imageSource: root.settings.controlCentreIconSource
            
            active: root.activeModuleId === "control-centre"

            onActivated: (requestedId) =>
                root.moduleRequested(requestedId)
        }

    }
}
