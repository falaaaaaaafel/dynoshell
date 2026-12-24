import QtQuick
import ".."

// Settings > Keyboard: one shortcut per shell action. Click a field and
// press the keys, or type e.g. SUPER+SHIFT+space and press Enter
// (ShortcutField). The shortcuts for windows are in Settings > Windows
// (WindowShortcutList).
Column {
    id: root

    required property var settings
    required property var keybindingsManager
    required property string configDirectory

    width: parent ? parent.width : 400
    spacing: 12

    // Each shortcut is its own rounded box, so the Keyboard page that shows
    // this page draws no card behind it (see SettingsBoxedLists).
    readonly property bool drawsOwnRows: true

    // For tests.
    readonly property alias rows: rowRepeater

    // The person's own Hyprland shortcuts, for the clash question of a typed
    // shortcut (a capture reads them again).
    Component.onCompleted: root.keybindingsManager.readForeign()

    SettingsHint {
        settings: root.settings
        size: 10
        text: "Shortcuts are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and re-applied after a reload while DynoShell runs. To have them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/keybinds.lua\")  to hyprland.lua (pcall keeps a missing file from breaking the config).\n\nClick a field and press the keys. While a field listens, Hyprland's own shortcuts are paused, so keys like SUPER+Q or SUPER+L reach the field instead of closing a window or locking the screen; Escape cancels. You can also type a shortcut, for example SUPER+SHIFT+space, and press Enter.\n\nA shortcut needs SUPER, CTRL or ALT. If another action or your own Hyprland config already uses the keys, DynoShell asks before it takes them."
    }

    SettingsHint {
        settings: root.settings
        visible: root.keybindingsManager.status.length > 0 && !root.keybindingsManager.statusAboutWindows
        text: root.keybindingsManager.status
        color:
            root.keybindingsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent
    }

    // The question for a shortcut that is already used (the status line
    // above holds the text).
    Flow {
        objectName: "conflictActions"

        width: parent.width
        spacing: 8

        visible: root.keybindingsManager.pending !== null && !root.keybindingsManager.statusAboutWindows

        SettingsButton {
            objectName: "useAnywayButton"

            settings: root.settings
            label: "Use it anyway"
            prominent: true

            onClicked: root.keybindingsManager.confirmPending()
        }

        SettingsButton {
            objectName: "cancelConflictButton"

            settings: root.settings
            label: "Cancel"

            onClicked: root.keybindingsManager.cancelPending()
        }
    }

    // Shown while a field listens.
    SettingsHint {
        settings: root.settings
        objectName: "captureHint"
        visible: root.keybindingsManager.captureId !== ""
        text:
            root.keybindingsManager.captureProblem !== ""
            ? root.keybindingsManager.captureProblem
            : root.keybindingsManager.capturePaused
              ? "Hyprland shortcuts are paused. Press the new shortcut, or Escape to cancel."
              : "Press the new shortcut, or Escape to cancel."
        color:
            root.keybindingsManager.captureProblem !== ""
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent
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

        // Shown when Hyprland did not take a change (or did not answer).
        SettingsButton {
            objectName: "retryButton"

            settings: root.settings
            label: "Try again"
            visible: root.keybindingsManager.needsResync === true

            onClicked: root.keybindingsManager.retry()
        }
    }

    Repeater {
        id: rowRepeater

        model: root.keybindingsManager.actions

        delegate: Rectangle {
            id: row

            required property var modelData

            // For tests.
            readonly property alias fieldInput: field.input
            readonly property alias clearItem: clearButton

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
                font.pixelSize: root.settings.textSize(12)
                font.weight: root.settings.normalFontWeight

                elide: Text.ElideRight
            }

            ShortcutField {
                id: field

                anchors.right: clearButton.left
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                keybindingsManager: root.keybindingsManager
                action: row.modelData
            }

            SettingsButton {
                id: clearButton

                anchors.right: parent.right
                anchors.rightMargin: 8
                anchors.verticalCenter: parent.verticalCenter

                settings: root.settings
                label: "Clear"
                enabled: field.current !== ""

                onClicked: root.keybindingsManager.setBinding(row.modelData.id, "")
            }
        }
    }

    SettingsMovedLink {
        settings: root.settings
        name: "Moving, resizing and arranging windows"
        verb: "gets shortcuts in"
        page: "windows"
        tab: "shortcuts"
    }
}
