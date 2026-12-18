import QtQuick
import ".."

// Settings > Configuration: reset, export / import and profiles.
Column {
    id: root

    required property var settings
    required property var configManager
    required property string configDirectory

    signal importRequested()

    width: parent ? parent.width : 400
    spacing: 14

    Text {
        textFormat: Text.PlainText
        text: "Configuration"

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        text: "Settings are stored in " + root.configDirectory + "/settings.json and saved automatically."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
        wrapMode: Text.WordWrap
    }

    // Result of the last action.
    Text {
        textFormat: Text.PlainText
        width: parent.width

        visible: root.configManager.status.length > 0

        text: root.configManager.status

        color:
            root.configManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }

    // =================================
    // PROFILES
    // =================================

    Text {
        textFormat: Text.PlainText
        text: "Profiles"

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        text: "A profile stores appearance, layout, motion and popup sizes. Location, muted apps and the OS logo are not included."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
        wrapMode: Text.WordWrap
    }

    Repeater {
        model: root.configManager.profileNames

        delegate: Rectangle {
            id: profileRow

            required property string modelData

            width: root.width
            height: 44
            radius: 12

            color: root.settings.popupColors.common.surfaceContainerHigh

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: applyButton.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                text: profileRow.modelData

                color: root.settings.popupColors.common.text

                font.family: root.settings.fontFamily
                font.pixelSize: 12

                elide: Text.ElideRight
            }

            SettingsButton {
                id: applyButton

                anchors.right: deleteButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: "Apply"
                prominent: true

                onClicked: root.configManager.applyProfile(profileRow.modelData)
            }

            SettingsButton {
                id: deleteButton

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: "Delete"
                danger: true

                onClicked: root.configManager.deleteProfile(profileRow.modelData)
            }
        }
    }

    Text {
        textFormat: Text.PlainText
        visible: root.configManager.profileNames.length === 0

        text: "No profiles yet."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }

    SettingsTextField {
        id: profileName

        settings: root.settings

        title: "Save current settings as"
        placeholder: "Profile name, e.g. Work"
        maximumLength: 32

        value: ""

        onValueEdited: nextValue => {
            // Saved with the button below; Enter saves as well.
            if (nextValue.length > 0 && root.configManager.saveProfile(nextValue))
                profileName.value = ""
        }
    }

    // =================================
    // EXPORT / IMPORT / RESET
    // =================================

    Text {
        textFormat: Text.PlainText
        text: "Backup"

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        text: "Export writes " + root.configDirectory + "/export.json (settings only; saved profiles stay on this machine). To import, place a file named import.json in the same folder."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
        wrapMode: Text.WordWrap
    }

    Flow {
        width: parent.width
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: "Export"

            onClicked: {
                root.configManager.exportNow()
                root.configManager.report("Exported to " + root.configDirectory + "/export.json.", false)
            }
        }

        SettingsButton {
            settings: root.settings
            label: "Import"

            onClicked: root.importRequested()
        }

        SettingsButton {
            settings: root.settings
            label: "Reset to defaults"
            danger: true

            onClicked: root.configManager.resetToDefaults()
        }
    }
}
