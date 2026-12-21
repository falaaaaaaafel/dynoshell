import QtQuick
import ".."

Column {
    id: root

    required property var settings
    property var capabilities: null
    property string appVersion: ""
    property string configDirectory: ""

    width: parent ? parent.width : 400
    spacing: 12

    PageStage {
        settings: root.settings
        mode: "about"
        label: root.appVersion !== "" ? "Version " + root.appVersion : ""
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: root.appVersion !== ""
            ? "DynoShell " + root.appVersion
            : "DynoShell"
        color: root.settings.popupColors.common.text
        font.pixelSize: root.settings.textSize(13)
        font.weight: root.settings.normalFontWeight
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        width: parent.width

        text: "A modular Quickshell desktop shell for Hyprland, built around a centralized geometry, appearance and motion system."

        color: root.settings.popupColors.common.secondaryText
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight
        wrapMode: Text.WordWrap
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Preferences are stored in "
            + (root.configDirectory !== "" ? root.configDirectory : "~/.config/dynoshell")
            + "/settings.json."

        color: root.settings.popupColors.common.secondaryText
        font.pixelSize: root.settings.textSize(10)
        font.weight: root.settings.normalFontWeight
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        visible: root.capabilities !== null && root.capabilities.ready

        text: root.capabilities && root.capabilities.missing.length === 0
            ? "All optional tools were found."
            : "Optional tools not found:"

        color: root.settings.popupColors.common.text
        font.pixelSize: root.settings.textSize(12)
        font.weight: root.settings.normalFontWeight
        topPadding: 6
    }

    Repeater {
        model: root.capabilities ? root.capabilities.missing : []

        delegate: Text {
            font.family: root.settings.fontFamily
            required property var modelData

            width: root.width

            text: modelData.name + " — " + modelData.feature

            color: root.settings.popupColors.common.secondaryText
            font.pixelSize: root.settings.textSize(10)
            font.weight: root.settings.normalFontWeight
            elide: Text.ElideRight
        }
    }
}
