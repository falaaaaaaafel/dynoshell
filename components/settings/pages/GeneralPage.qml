import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "General"
        color: root.settings.popupColors.common.text
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    SettingsSlider {
        settings: root.settings

        title: "Island top offset"
        description: "Distance between the Island and the top edge."

        value: root.preferences.topOffset

        minimum: 8
        maximum: 48
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.topOffset = Math.round(value)
    }

    SettingsSlider {
        settings: root.settings

        title: "Window spacing"
        description: "Distance between the Island and tiled application windows."

        value: root.preferences.idleWindowGap

        minimum: 0
        maximum: 32
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.idleWindowGap = Math.round(value)
    }
}
