import QtQuick
import ".."

// Settings > Sound & Display: output and input devices, volume, the
// microphone, the volume of each app, and screen brightness. Volume and
// brightness come from the same service as the Control Centre (wpctl,
// brightnessctl, ddcutil), so both always agree; devices, the microphone and
// apps come from AudioDevicesManager (pactl), which runs only while this page
// is open.
Column {
    id: root

    required property var settings

    // SystemLevelsManager, or null when the window runs without it.
    property var levelsService: null

    // AudioDevicesManager, or null when the window runs without it.
    property var audioService: null

    width: parent ? parent.width : 400
    spacing: 18

    readonly property bool hasService: root.levelsService !== null
    readonly property bool volumeUsable:
        root.hasService && root.levelsService.volumeAvailable === true
    readonly property bool hasAudio: root.audioService !== null
    readonly property bool audioUsable:
        root.hasAudio && root.audioService.available === true
    readonly property var currentInput:
        root.audioUsable ? root.audioService.currentInput : null

    function deviceOptions(devices) {
        return (devices || []).map(device => ({
            value: device.name,
            label: device.label,
            icon: device.icon
        }))
    }

    readonly property bool brightnessUsable:
        root.hasService && root.levelsService.brightnessAvailable === true

    // The service reads the levels when the page opens and keeps them current
    // only while this page is shown (the window tells the shell).
    Component.onCompleted: if (root.hasService) root.levelsService.refresh()

    SettingsSection {
        settings: root.settings
        heading: "Output"
        icon: "sound"
    }

    SettingsDropdown {
        settings: root.settings
        visible: root.audioUsable && root.audioService.outputs.length > 0

        title: "Output device"
        description: "Where sound plays: speakers, headphones or a monitor."
        icon: root.audioUsable && root.audioService.currentOutput
            ? root.audioService.currentOutput.icon
            : "sound"

        options: root.deviceOptions(root.audioUsable ? root.audioService.outputs : [])
        value: root.audioUsable && root.audioService.currentOutput ? root.audioService.currentOutput.name : ""

        onValueEdited: next => root.audioService.setDefaultOutput(next)
    }

    SettingsSlider {
        settings: root.settings
        visible: root.volumeUsable

        title: "Volume"
        icon: "sound"
        description: "Output volume of the default speakers or headphones."

        value: root.volumeUsable ? root.levelsService.volume : 0

        minimum: 0
        maximum: 100
        stepSize: 1
        unit: " %"

        onValueEdited: value =>
            root.levelsService.setVolume(Math.round(value))
    }

    SettingsToggle {
        settings: root.settings
        visible: root.volumeUsable

        title: "Mute"
        icon: "muted"
        description: "Silence the output without changing the volume."

        value: root.volumeUsable ? root.levelsService.muted : false

        onValueEdited: value =>
            root.levelsService.toggleMute()
    }

    Text {
        visible: !root.volumeUsable

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasService
            ? "Volume control is not available. It needs PipeWire with the wpctl command; check the About page."
            : "Volume control is not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    // =================================
    // INPUT
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Input"
        icon: "mic"
    }

    SettingsDropdown {
        settings: root.settings
        visible: root.audioUsable && root.audioService.inputs.length > 0

        title: "Input device"
        description: "The microphone apps record from."
        icon: root.currentInput ? root.currentInput.icon : "mic"

        options: root.deviceOptions(root.audioUsable ? root.audioService.inputs : [])
        value: root.currentInput ? root.currentInput.name : ""

        onValueEdited: next => root.audioService.setDefaultInput(next)
    }

    SettingsSlider {
        settings: root.settings
        visible: root.currentInput !== null

        title: "Microphone volume"
        icon: "mic"
        description: "How loud the microphone records."

        enabled: root.currentInput !== null && !root.currentInput.muted

        value: root.currentInput ? Math.max(0, root.currentInput.volume) : 0

        minimum: 0
        maximum: 100
        stepSize: 1
        unit: " %"

        onValueEdited: value => root.audioService.setInputVolume(Math.round(value))
    }

    SettingsToggle {
        settings: root.settings
        visible: root.currentInput !== null

        title: "Mute microphone"
        icon: "muted"
        description: "No app hears the microphone while this is on."

        value: root.currentInput ? root.currentInput.muted : false

        onValueEdited: value => root.audioService.setInputMuted(value)
    }

    Text {
        visible: root.audioUsable && root.audioService.inputs.length === 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "No microphone was found."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    // =================================
    // APPS
    // =================================

    SettingsSection {
        settings: root.settings
        visible: root.audioUsable
        heading: "Apps"
        description: "The volume of each app that is playing sound now."
        icon: "apps"
    }

    Repeater {
        model: root.audioUsable ? root.audioService.streams : []

        delegate: Item {
            id: appRow

            required property var modelData

            // For the boxed list and the window's search.
            readonly property string title: modelData.label

            width: root.width
            height: appSlider.height

            SettingsSlider {
                id: appSlider

                anchors.left: parent.left
                anchors.right: muteButton.left
                anchors.rightMargin: 8

                settings: root.settings

                title: appRow.modelData.label
                description: appRow.modelData.detail
                icon: "apps"

                enabled: !appRow.modelData.muted

                value: Math.max(0, Math.min(root.audioService.maximumPercent, appRow.modelData.volume))
                minimum: 0
                maximum: 100
                stepSize: 1
                unit: " %"

                onValueEdited: value =>
                    root.audioService.setStreamVolume(appRow.modelData.index, Math.round(value))
            }

            SettingsIconButton {
                id: muteButton

                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                icon: appRow.modelData.muted ? "muted" : "sound"
                label: appRow.modelData.muted ? "Unmute " + appRow.modelData.label : "Mute " + appRow.modelData.label

                onClicked: root.audioService.setStreamMuted(appRow.modelData.index, !appRow.modelData.muted)
            }
        }
    }

    Text {
        visible: root.audioUsable && root.audioService.streams.length === 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "No app is playing sound right now."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Text {
        visible: root.hasAudio && root.audioService.loaded && !root.audioService.available

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasAudio
            ? "Devices, the microphone and app volumes are not available. " + root.audioService.problem
            : ""

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    SettingsSection {
        settings: root.settings
        heading: "Display"
        icon: "display"
    }

    SettingsSlider {
        settings: root.settings
        visible: root.brightnessUsable

        title: "Brightness"
        icon: "brightness"
        description: "One level for the built-in screen and every external monitor that supports DDC/CI."

        value: root.brightnessUsable ? root.levelsService.brightness : 0

        // The service never goes below 5 %, so the screen cannot be turned fully dark.
        minimum: 5
        maximum: 100
        stepSize: 1
        unit: " %"

        onValueEdited: value =>
            root.levelsService.setBrightness(Math.round(value))
    }

    Text {
        visible: root.brightnessUsable
            && root.levelsService.externalDisplays !== undefined
            && root.levelsService.externalDisplays.length > 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: {
            if (!visible)
                return ""

            const names = root.levelsService.externalDisplays.map(d => d.name || "External monitor")
            return "External monitors: " + names.join(", ") + "."
        }

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }

    Text {
        visible: !root.brightnessUsable

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasService
            ? "Brightness control is not available. It needs brightnessctl for a laptop screen, or ddcutil for an external monitor."
            : "Brightness control is not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }
}
