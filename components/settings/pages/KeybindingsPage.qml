import QtQuick
import ".."
import "../../data/Keybindings.js" as Keybindings

// Settings > Keybindings: one shortcut per shell action. Click a field and
// press the keys, or type e.g. SUPER+SHIFT+space and press Enter.
Column {
    id: root

    required property var settings
    required property var keybindingsManager
    required property string configDirectory

    width: parent ? parent.width : 400
    spacing: 12

    Text {
        textFormat: Text.PlainText
        text: "Keybindings"

        color: root.settings.popupColors.common.text

        font.family: root.settings.fontFamily
        font.pixelSize: 20
        font.weight: Font.Medium
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        text: "Shortcuts are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and re-applied after a reload while DynoShell runs. To have them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/keybinds.lua\")  to hyprland.lua (pcall keeps a missing file from breaking the config)."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
        wrapMode: Text.WordWrap
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        visible: root.keybindingsManager.status.length > 0

        text: root.keybindingsManager.status

        color:
            root.keybindingsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }

    Flow {
        width: parent.width
        spacing: 8

        SettingsButton {
            settings: root.settings
            label: "Use suggested"
            prominent: true

            onClicked: root.keybindingsManager.useSuggested()
        }

        SettingsButton {
            settings: root.settings
            label: "Clear all"
            danger: true

            onClicked: root.keybindingsManager.clearAll()
        }
    }

    Repeater {
        model: root.keybindingsManager.actions

        delegate: Rectangle {
            id: row

            required property var modelData

            readonly property string current:
                root.keybindingsManager.bindings[modelData.id] || ""

            width: root.width
            height: 44
            radius: 12

            color: root.settings.popupColors.common.surfaceContainerHigh

            Text {
                textFormat: Text.PlainText
                anchors.left: parent.left
                anchors.leftMargin: 14
                anchors.right: field.left
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter

                text: row.modelData.label

                color: root.settings.popupColors.common.text

                font.family: root.settings.fontFamily
                font.pixelSize: 12

                elide: Text.ElideRight
            }

            Rectangle {
                id: field

                anchors.right: clearButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                width: 190
                height: 30
                radius: height / 2

                color: root.settings.popupColors.common.surfaceContainer

                border.width: input.activeFocus ? 2 : 1
                border.color:
                    input.activeFocus
                    ? root.settings.popupColors.common.accent
                    : root.settings.popupColors.common.outlineVariant

                TextInput {
                    id: input

                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12

                    verticalAlignment: TextInput.AlignVCenter

                    text: row.current

                    maximumLength: 40
                    selectByMouse: true
                    clip: true

                    color: root.settings.popupColors.common.text
                    selectionColor: root.settings.popupColors.common.accent

                    font.family: root.settings.fontFamily
                    font.pixelSize: 11

                    // A modifier combination is captured as pressed.
                    Keys.onPressed: event => {
                        const spec = Keybindings.specFromQtKey(
                            event.key,
                            event.modifiers
                        )

                        if (spec === "")
                            return

                        event.accepted = true

                        if (root.keybindingsManager.setBinding(row.modelData.id, spec))
                            input.text = spec
                        else
                            input.text = row.current
                    }

                    // Escape cancels editing this field; it must not reach the
                    // window-wide Escape shortcut that closes Settings.
                    Keys.onShortcutOverride: event => {
                        if (event.key === Qt.Key_Escape)
                            event.accepted = true
                    }

                    Keys.onEscapePressed: {
                        input.text = row.current
                        input.focus = false
                    }

                    // Typed text is committed with Enter or on focus loss.
                    onEditingFinished: {
                        if (input.text === row.current)
                            return

                        if (!root.keybindingsManager.setBinding(row.modelData.id, input.text))
                            input.text = row.current
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.fill: parent

                        visible: input.text.length === 0 && !input.activeFocus

                        verticalAlignment: Text.AlignVCenter

                        text: "Not set"

                        color: root.settings.popupColors.common.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                    }

                    Text {
                        textFormat: Text.PlainText
                        anchors.fill: parent

                        visible: input.text.length === 0 && input.activeFocus

                        verticalAlignment: Text.AlignVCenter

                        text: "Press keys…"

                        color: root.settings.popupColors.common.secondaryText

                        font.family: root.settings.fontFamily
                        font.pixelSize: 11
                    }
                }
            }

            SettingsButton {
                id: clearButton

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: "Clear"
                enabled: row.current !== ""

                onClicked: root.keybindingsManager.setBinding(row.modelData.id, "")
            }
        }
    }
}
