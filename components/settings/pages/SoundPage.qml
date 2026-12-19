import QtQuick
import ".."

// Settings > Sound & Display: output volume and screen brightness. The values
// come from the same service as the Control Centre (wpctl, brightnessctl,
// ddcutil), so both always agree.
Column {
    id: root

    required property var settings

    // SystemLevelsManager, or null when the window runs without it.
    property var levelsService: null

    width: parent ? parent.width : 400
    spacing: 18

    readonly property bool hasService: root.levelsService !== null
    readonly property bool volumeUsable:
        root.hasService && root.levelsService.volumeAvailable === true
    readonly property bool brightnessUsable:
        root.hasService && root.levelsService.brightnessAvailable === true

    // The service reads the levels when the page opens and keeps them current
    // only while this page is shown (the window tells the shell).
    Component.onCompleted: if (root.hasService) root.levelsService.refresh()

    SettingsSection {
        settings: root.settings
        heading: "Sound"
    }

    SettingsSlider {
        settings: root.settings
        visible: root.volumeUsable

        title: "Volume"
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

    SettingsSection {
        settings: root.settings
        heading: "Display"
    }

    SettingsSlider {
        settings: root.settings
        visible: root.brightnessUsable

        title: "Brightness"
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
