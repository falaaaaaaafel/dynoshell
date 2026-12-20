import QtQuick
import "../../layout"
import ".."
import "../../theme/PaletteCatalog.js" as PaletteCatalog
import "../../data/OsLogoCatalog.js" as OsLogoCatalog

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    SettingsChoice {
        settings: root.settings

        title: "Appearance mode"
        description: "Dark or light surfaces for the Island, popups and this window."
        icon: "palette"

        options: [
            { value: "dark", label: "Dark", icon: "moon" },
            { value: "light", label: "Light", icon: "sun" }
        ]
        value: root.preferences.appearanceMode

        onValueEdited: next => root.preferences.appearanceMode = next
    }

    SettingsSection {
        settings: root.settings
        heading: "Colours"
        description: "The accent is the colour of switches, sliders, highlights and the Island's accents."
        icon: "palette"
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Accent theme"
        color: root.settings.popupColors.common.text
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Flow {
        width: parent.width
        spacing: 10

        Repeater {
            model: PaletteCatalog.getThemeList()

            delegate: Rectangle {
                id: themeCard

                required property var modelData

                readonly property bool chosen: root.preferences.accentThemeId === modelData.id

                width: 174
                height: 54

                radius: 13

                color:
                    themeCard.chosen
                    ? root.settings.popupColors.common.accentContainer
                    : themeArea.containsMouse
                      ? Qt.tint(root.settings.popupColors.common.surfaceContainerHigh, root.settings.popupColors.common.hover)
                      : root.settings.popupColors.common.surfaceContainerHigh

                border.width: themeCard.chosen ? 1 : 0
                border.color: root.settings.popupColors.common.accent

                Behavior on color {
                    enabled: root.settings.motion.global.motionEnabled
                    ColorAnimation { duration: 140 }
                }

                AdaptiveIcon {
                    anchors.right: parent.right
                    anchors.rightMargin: 12
                    anchors.verticalCenter: parent.verticalCenter

                    width: 14
                    height: 14
                    visible: themeCard.chosen

                    settings: root.settings
                    source: root.settings.settingsIconSource("check")
                    tintColor: root.settings.popupColors.common.textOnAccentContainer
                }

                Row {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    spacing: 10

                    Rectangle {
                        width: 22
                        height: 22

                        radius: 11

                        anchors.verticalCenter: parent.verticalCenter

                        color:
                            PaletteCatalog.getPalette(
                                modelData.id,
                                root.preferences.appearanceMode
                            ).primary
                    }

                    Text {
                        textFormat: Text.PlainText
                        font.family: root.settings.fontFamily
                        anchors.verticalCenter: parent.verticalCenter

                        text: modelData.label

                        color: root.settings.popupColors.common.text
                        font.pixelSize: 11
                    }
                }

                MouseArea {
                    id: themeArea

                    anchors.fill: parent

                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor

                    onClicked:
                        root.preferences.accentThemeId = modelData.id
                }
            }
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "Media colours"
        icon: "media"
    }

    SettingsToggle {
        settings: root.settings

        title: "Colours from the artwork"
        icon: "artwork"
        description: "While a track is playing, the system accent follows the colour of its cover. It returns to your accent theme when nothing plays."

        value: root.preferences.mediaAccentEnabled

        onValueEdited: value =>
            root.preferences.mediaAccentEnabled = value
    }

    SettingsSection {
        settings: root.settings
        heading: "Island identity"
        icon: "island"
    }

    // A long list of systems: a dropdown with each logo instead of a grid of
    // every logo on the page.
    SettingsDropdown {
        settings: root.settings

        title: "Operating System Logo"
        description: "The logo shown on the DynoShell island."
        icon: "logo"

        maxListHeight: 340

        options: OsLogoCatalog.entries.map(entry => ({
            value: entry.id,
            label: entry.label,
            icon: root.settings.osLogoSourceFor(entry.id),
            tint: true
        }))
        value: OsLogoCatalog.canonicalId(root.preferences.osLogoId)

        onValueEdited: next => root.preferences.osLogoId = next
    }
}
