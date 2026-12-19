import QtQuick
import ".."

Column {
    id: root

    required property var settings
    property var capabilities: null
    property string appVersion: ""

    width: parent ? parent.width : 400
    spacing: 12

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "About"
        color: root.settings.popupColors.common.text
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: root.appVersion !== ""
            ? "DynoShell " + root.appVersion
            : "DynoShell"
        color: root.settings.popupColors.common.text
        font.pixelSize: 13
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        width: parent.width

        text: "A modular Quickshell desktop shell for Hyprland, built around a centralized geometry, appearance and motion system."

        color: root.settings.popupColors.common.secondaryText
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        text: "Preferences are stored in ~/.config/dynoshell/settings.json."

        color: root.settings.popupColors.common.secondaryText
        font.pixelSize: 10
    }

    Text {
        textFormat: Text.PlainText
        font.family: root.settings.fontFamily
        visible: root.capabilities !== null && root.capabilities.ready

        text: root.capabilities && root.capabilities.missing.length === 0
            ? "All optional tools were found."
            : "Optional tools not found:"

        color: root.settings.popupColors.common.text
        font.pixelSize: 12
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
            font.pixelSize: 10
            elide: Text.ElideRight
        }
    }
}
