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

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Appearance mode"
        color: root.settings.popupColors.common.text
        font.pixelSize: 12
    }

    Flow {
        width: parent.width
        spacing: 8

        Repeater {
            model: ["dark", "light"]

            delegate: Rectangle {
                width: 130
                height: 42

                radius: 12

                color:
                    root.preferences.appearanceMode === modelData
                    ? root.settings.popupColors.common.accentContainer
                    : root.settings.popupColors.common.surfaceContainerHigh

                Text {
                    textFormat: Text.PlainText
                    font.family: root.settings.fontFamily
                    anchors.centerIn: parent

                    text:
                        modelData === "dark"
                        ? "Dark"
                        : "Light"

                    color: root.settings.popupColors.common.text
                    font.pixelSize: 11
                }

                MouseArea {
                    anchors.fill: parent

                    cursorShape: Qt.PointingHandCursor

                    onClicked:
                        root.preferences.appearanceMode = modelData
                }
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Accent theme"
        color: root.settings.popupColors.common.text
        font.pixelSize: 12
    }

    Flow {
        width: parent.width
        spacing: 10

        Repeater {
            model: PaletteCatalog.getThemeList()

            delegate: Rectangle {
                required property var modelData

                width: 174
                height: 54

                radius: 13

                color:
                    root.preferences.accentThemeId === modelData.id
                    ? root.settings.popupColors.common.accentContainer
                    : root.settings.popupColors.common.surfaceContainerHigh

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
                    anchors.fill: parent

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
    }

    SettingsToggle {
        settings: root.settings

        title: "Colours from the artwork"
        description: "While a track is playing, the system accent follows the colour of its cover. It returns to your accent theme when nothing plays."

        value: root.preferences.mediaAccentEnabled

        onValueEdited: value =>
            root.preferences.mediaAccentEnabled = value
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Operating System Logo"

        color: root.settings.popupColors.common.text
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        width: parent.width

        text: "Choose the operating system identity displayed on the DynoShell island."

        color: root.settings.popupColors.common.secondaryText
        font.pixelSize: 10
        wrapMode: Text.WordWrap
    }

    Flow {
        width: parent.width
        spacing: 10

        Repeater {
            model: OsLogoCatalog.entries

            delegate: Rectangle {
                required property var modelData

                width: 116
                height: 92

                radius: 12

                color:
                    OsLogoCatalog.canonicalId(root.preferences.osLogoId) === modelData.id
                    ? root.settings.popupColors.common.accentContainer
                    : root.settings.popupColors.common.surfaceContainerHigh

                border.width:
                    OsLogoCatalog.canonicalId(root.preferences.osLogoId) === modelData.id ? 1 : 0

                border.color:
                    root.settings.popupColors.common.accent

                AdaptiveIcon {
                    anchors.top: parent.top
                    anchors.topMargin: 8
                    anchors.horizontalCenter: parent.horizontalCenter

                    settings: root.settings
                    tintColor: root.settings.popupColors.common.text

                    width: 34
                    height: 34

                    source:
                        root.settings.osLogoSourceFor(modelData.id)
                }

                Text {
                    textFormat: Text.PlainText
                    font.family: root.settings.fontFamily
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 8

                    anchors.horizontalCenter: parent.horizontalCenter

                    width: parent.width - 8

                    text: modelData.label

                    horizontalAlignment: Text.AlignHCenter

                    color: root.settings.popupColors.common.text

                    font.pixelSize: 9
                    elide: Text.ElideRight
                }

                MouseArea {
                    anchors.fill: parent

                    cursorShape: Qt.PointingHandCursor

                    onClicked:
                        root.preferences.osLogoId = modelData.id
                }
            }
        }
    }
}
