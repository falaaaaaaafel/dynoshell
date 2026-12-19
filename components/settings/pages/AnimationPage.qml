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
        text: "Animation"
        color: root.settings.popupColors.common.text
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    SettingsToggle {
        settings: root.settings
        title: "Enable animations"
        description: "Enable animated transitions throughout the shell."

        value: root.preferences.animationsEnabled

        onValueEdited: value =>
            root.preferences.animationsEnabled = value
    }

    SettingsToggle {
        settings: root.settings
        title: "Reduced motion"
        description: "Minimize animated movement."

        value: root.preferences.reducedMotion

        onValueEdited: value =>
            root.preferences.reducedMotion = value
    }

    SettingsToggle {
        settings: root.settings
        title: "Low resource mode"
        description: "Reduce visual effects and animation workload."

        value: root.preferences.lowResourceMode

        onValueEdited: value =>
            root.preferences.lowResourceMode = value
    }

    SettingsSlider {
        settings: root.settings

        title: "Animation speed"

        value: root.preferences.motionSpeed

        minimum: 0.5
        maximum: 2.0
        stepSize: 0.05
        decimals: 2
        unit: "×"

        onValueEdited: value =>
            root.preferences.motionSpeed = value
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Motion preset"
        color: root.settings.popupColors.common.text
        font.pixelSize: 12
    }

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: [
                { id: "snappy", label: "Snappy" },
                { id: "smooth", label: "Smooth" },
                { id: "gentle-spring", label: "Gentle spring" }
            ]

            delegate: Rectangle {
                required property var modelData

                width: 125
                height: 40

                radius: 12

                color:
                    root.preferences.motionPreset === modelData.id
                    ? root.settings.popupColors.common.accentContainer
                    : root.settings.popupColors.common.surfaceContainerHigh

                Text {
                    textFormat: Text.PlainText
                    font.family: root.settings.fontFamily
                    anchors.centerIn: parent

                    text: modelData.label

                    color: root.settings.popupColors.common.text
                    font.pixelSize: 10
                }

                MouseArea {
                    anchors.fill: parent

                    onClicked:
                        root.preferences.motionPreset = modelData.id
                }
            }
        }
    }
}
