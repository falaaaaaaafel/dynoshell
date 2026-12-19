import QtQuick
import ".."
import "../../data/Keybindings.js" as Keybindings

// Settings > Lock Screen: DynoShell's own lock screen (off by default), its
// shortcut and what to do if DynoShell stops while the screen is locked.
Column {
    id: root

    required property var settings
    required property var preferences
    required property var keybindingsManager
    required property var lockScreenManager

    width: parent ? parent.width : 400
    spacing: 18

    readonly property string lockShortcut: root.keybindingsManager.specFor("lock")

    // Problem with the shortcut, shown under its field.
    property string shortcutProblem: ""

    function setShortcut(text) {
        if (root.keybindingsManager.setBinding("lock", text)) {
            root.shortcutProblem = ""
            return true
        }

        root.shortcutProblem = root.keybindingsManager.status
        return false
    }

    SettingsSection {
        settings: root.settings
        heading: "What it looks like"
        description: "A lock screen in the style of macOS: a large clock, your picture and a password field over a blurred copy of the desktop. While locked, the Island becomes a round pill with a padlock that opens when you unlock."
    }

    SettingsToggle {
        settings: root.settings

        title: "Use DynoShell lock screen"
        description: "Off: locking runs hyprlock, as before. On: DynoShell locks the screen itself and checks your login password."
        value: root.preferences.lockScreenEnabled === true

        onValueEdited: nextValue => {
            root.preferences.lockScreenEnabled = nextValue

            // Turning it on gives it the usual shortcut if it has none yet.
            if (nextValue && root.lockShortcut === "")
                root.setShortcut(Keybindings.LOCK_SHORTCUT)
        }
    }

    SettingsTextField {
        settings: root.settings

        title: "Lock shortcut"
        description: "Keys that lock the screen, for example SUPER+L. Leave empty for none. Also listed under Keyboard."
        placeholder: Keybindings.LOCK_SHORTCUT
        value: root.lockShortcut
        problem: root.shortcutProblem

        onValueEdited: nextValue => root.setShortcut(nextValue)
    }

    SettingsButton {
        settings: root.settings

        label: "Lock now"
        prominent: true
        enabled: root.preferences.lockScreenEnabled === true

        onClicked: root.lockScreenManager.lock()
    }

    Text {
        textFormat: Text.PlainText
        width: parent.width

        visible: root.lockScreenManager.lastError !== ""
        text: root.lockScreenManager.lastError
        color: root.settings.popupColors.common.error

        font.family: root.settings.fontFamily
        font.pixelSize: 11
        wrapMode: Text.WordWrap
    }

    SettingsSection {
        settings: root.settings
        heading: "If something goes wrong"
        description: "If DynoShell stops while the screen is locked, the screen stays locked: Hyprland shows its own warning instead of your desktop. Start DynoShell again and it locks at once and asks for your password. To do that, press Ctrl+Alt+F3, log in, and run:  hyprctl --instance 0 eval 'hl.exec_cmd(\"qs -c dynoshell --no-duplicate\")'  then go back with Ctrl+Alt+F1 (or the number your desktop was on)."
    }

    SettingsInfoRow {
        settings: root.settings

        label: "Password check"
        value: "The system's login check (PAM \"login\")"
    }

    SettingsInfoRow {
        settings: root.settings

        label: "Your picture"
        value: root.lockScreenManager.avatarPath !== "" ? root.lockScreenManager.avatarPath : "~/.face"
    }
}
