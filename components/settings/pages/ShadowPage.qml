import QtQuick
import ".."

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 360
    spacing: 14

    readonly property var colorOptions: [
        { label: "Black", value: "#000000" },
        { label: "Graphite", value: "#171B24" },
        { label: "Slate", value: "#1D2635" },
        { label: "Violet", value: "#30233E" }
    ]

    Text {
        text: "Global Shadow"

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    Text {
        width: parent.width

        text: "Customize shadow appearance across Dynamic Island and Settings."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10

        wrapMode: Text.WordWrap
    }

    SettingsToggle {
        settings: root.settings

        title: "Enable shadows"

        description: "Enable or disable global surface shadows."

        value: root.preferences.shadowEnabled

        onValueEdited: value =>
            root.preferences.shadowEnabled = value
    }

    Text {
        text: "Shadow color"

        color: root.settings.popupColors.common.text

        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Flow {
        width: parent.width
        spacing: 12

        Repeater {
            model: root.colorOptions

            delegate: Column {
                required property var modelData

                width: 68
                spacing: 5

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter

                    width: 32
                    height: 32

                    radius: 16

                    color: modelData.value

                    border.width:
                        root.preferences.shadowColor === modelData.value
                        ? 2
                        : 1

                    border.color:
                        root.preferences.shadowColor === modelData.value
                        ? root.settings.popupColors.common.accent
                        : root.settings.popupColors.common.secondaryText

                    MouseArea {
                        anchors.fill: parent

                        cursorShape: Qt.PointingHandCursor

                        onClicked:
                            root.preferences.shadowColor =
                                modelData.value
                    }
                }

                Text {
                    anchors.horizontalCenter: parent.horizontalCenter

                    text: modelData.label

                    color: root.settings.popupColors.common.secondaryText

                    font.pixelSize: 9
                }
            }
        }
    }

    SettingsSlider {
        settings: root.settings

        title: "Opacity"

        description: "Shadow transparency."

        value: root.preferences.shadowOpacity

        minimum: 0
        maximum: 1
        stepSize: 0.01
        decimals: 2

        onValueEdited: value =>
            root.preferences.shadowOpacity = value
    }

    SettingsSlider {
        settings: root.settings

        title: "Blur"

        description: "Softness of the shadow."

        value: root.preferences.shadowBlur

        minimum: 0
        maximum: 48
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowBlur = value
    }

    SettingsSlider {
        settings: root.settings

        title: "Spread"

        description: "Expansion of the shadow around the surface."

        value: root.preferences.shadowSpread

        minimum: 0
        maximum: 16
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowSpread = value
    }

    SettingsSlider {
        settings: root.settings

        title: "Horizontal offset"

        value: root.preferences.shadowOffsetX

        minimum: -24
        maximum: 24
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowOffsetX = Math.round(value)
    }

    SettingsSlider {
        settings: root.settings

        title: "Vertical offset"

        value: root.preferences.shadowOffsetY

        minimum: -24
        maximum: 24
        stepSize: 1
        unit: " px"

        onValueEdited: value =>
            root.preferences.shadowOffsetY = Math.round(value)
    }
}