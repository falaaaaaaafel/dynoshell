import Quickshell
import Quickshell.Services.UPower
import QtQuick
import "../layout"
import "../media"

Item {
    id: root

    required property var settings
    required property var timeSource
    required property var inputManager

    // Currently active popup module.
    property string activeModuleId: ""

    // Mini media player (IdleTransientManager): the cover sits on the left end
    // and the waveform on the right end of the module, like on the idle surface.
    // Both take no room without a track.
    property bool mediaPresent: false
    property bool mediaPlaying: false
    property url mediaArtUrl: ""

    // Privacy dots: red before the OS logo while an app uses the microphone,
    // orange at the right end while the screen is being recorded.
    property bool microphoneInUse: false
    property bool screenRecording: false

    // Workspaces that hold a window (WorkspaceManager.items / shown).
    property var workspaceItems: []
    property bool workspacesShown: false

    signal workspaceRequested(int workspaceId)

    readonly property alias workspaceIndicator: workspaceIndicator
    readonly property alias microphoneDot: microphoneDot
    readonly property alias recordingDot: recordingDot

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

    // Same cover and waveform size as the idle surface; the taller module
    // keeps the cover concentric with the rounded end.
    readonly property var decor:
        settings.mediaDecor(settings.pillHeight, 0)

    readonly property real mediaEdge:
        (settings.moduleHeight - decor.art) / 2

    readonly property real leadingWidth:
        mediaPresent
        ? mediaEdge + decor.art + settings.itemSpacing
        : settings.moduleHorizontalPadding

    readonly property real trailingWidth:
        mediaPresent
        ? settings.itemSpacing + settings.mediaWaveWidth + mediaEdge
        : settings.moduleHorizontalPadding

    implicitWidth:
        leadingWidth
        + moduleRow.implicitWidth
        + trailingWidth

    implicitHeight: settings.moduleHeight

    width: implicitWidth
    height: implicitHeight

    Row {
        id: moduleRow

        // Keep the natural width of all modules.
        width: implicitWidth
        height: parent.height

        // Always center the same-width module group (cover and waveform
        // included) and keep it beside the cover.
        x: (parent.width - root.implicitWidth) / 2 + root.leadingWidth
        y: 0

        // Never distribute extra surface width into gaps.
        spacing: root.settings.moduleSpacing

        PrivacyDot {
            id: microphoneDot

            settings: root.settings
            slotHeight: parent.height
            active: root.microphoneInUse
            color: "#FF453A"
        }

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

        // Workspaces with windows, between the logo and the clock.
        WorkspaceIndicator {
            id: workspaceIndicator

            settings: root.settings
            items: root.workspaceItems
            shown: root.workspacesShown

            onWorkspaceRequested: workspaceId => root.workspaceRequested(workspaceId)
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
            // The glyph is drawn smaller than the other icons; the number
            // keeps the size it has on a full-size glyph.
            readonly property real batteryHeight: Math.round(glyphHeight * 0.84)

            iconSlotWidth: Math.round(batteryHeight * 97.5 / 46)

            iconContent: Component {
                BatteryIcon {
                    anchors.centerIn: parent

                    settings: root.settings

                    height: batteryButton.batteryHeight
                    numberPixelSize: batteryButton.glyphHeight * 29 / 46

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

        PrivacyDot {
            id: recordingDot

            settings: root.settings
            slotHeight: parent.height
            active: root.screenRecording
            color: "#FF9F0A"
        }
    }

    // =================================
    // MEDIA: COVER (LEFT) AND WAVEFORM (RIGHT)
    // =================================

    readonly property real contentLeft:
        (width - implicitWidth) / 2

    readonly property bool mediaHighlighted:
        coverHover.hovered
        || waveHover.hovered
        || coverTap.pressed
        || waveTap.pressed
        || root.activeModuleId === "control-centre"

    CoverArtwork {
        settings: root.settings

        x: root.contentLeft + root.mediaEdge
        anchors.verticalCenter: parent.verticalCenter

        diameter: root.decor.art
        source: root.mediaArtUrl

        glyphColor: root.settings.pillColors.moduleIconColor

        visible: root.mediaPresent
        opacity: root.mediaPlaying ? 1.0 : 0.7
    }

    Waveform {
        settings: root.settings

        x: root.contentLeft + root.implicitWidth - root.mediaEdge - width
        anchors.verticalCenter: parent.verticalCenter

        barCount: root.settings.mediaWaveBars
        barWidth: root.settings.mediaWaveBarWidth
        barSpacing: root.settings.mediaWaveBarSpacing
        maxHeight: root.decor.waveHeight
        restHeight: 2.5

        visible: root.mediaPresent
        playing: root.mediaPlaying

        color: root.mediaHighlighted
            ? root.settings.pillColors.activeColor
            : root.settings.mediaTinted(root.settings.pillColors.moduleIconColor, 1.0)
    }

    // Clicking the cover or the waveform opens the Control Centre.
    Item {
        x: root.contentLeft
        width: root.leadingWidth
        height: parent.height

        visible: root.mediaPresent

        TapHandler {
            id: coverTap

            acceptedButtons: Qt.LeftButton

            onTapped: root.moduleRequested("control-centre")
        }

        HoverHandler {
            id: coverHover

            cursorShape: Qt.PointingHandCursor
        }
    }

    Item {
        x: root.contentLeft + root.implicitWidth - root.trailingWidth
        width: root.trailingWidth
        height: parent.height

        visible: root.mediaPresent

        TapHandler {
            id: waveTap

            acceptedButtons: Qt.LeftButton

            onTapped: root.moduleRequested("control-centre")
        }

        HoverHandler {
            id: waveHover

            cursorShape: Qt.PointingHandCursor
        }
    }
}
