import QtQuick
import ".."

// Settings > Keyboard: layouts, typing options and the shortcuts that open the
// Island's popups. Layouts come from InputManager, typing options from
// InputOptionsManager, shortcuts from KeybindingsManager (the Shortcuts
// section is the KeybindingsPage).
Column {
    id: root

    required property var settings

    // InputManager (layouts), InputOptionsManager (typing) and
    // KeybindingsManager (shortcuts). Each may be null when the window runs
    // without it; that part then shows a short note instead of controls.
    property var inputManager: null
    property var inputOptionsManager: null
    property var keybindingsManager: null
    property string configDirectory: ""

    width: parent ? parent.width : 400
    spacing: 14

    readonly property bool hasLayouts: root.inputManager !== null
    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective:
        root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var layouts:
        root.hasLayouts ? root.inputManager.configuredLayouts : []
    readonly property bool layoutsBusy:
        root.hasLayouts && root.inputManager.layoutConfigBusy === true

    // Layouts that can still be added.
    readonly property var addable: {
        if (!root.hasLayouts)
            return []

        return root.inputManager.availableLayouts.filter(
            item => root.layouts.indexOf(item.code) < 0)
    }

    // The options this page owns (for its reset button).
    readonly property var ownedOptions: [
        "repeatRate", "repeatDelay", "numlock", "capsLock", "composeKey", "layoutSwitch"
    ]

    // =================================
    // LAYOUTS
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Layouts"
        description: "The first layout is the one the keyboard starts with. Drag a layout by its grip, or use the arrows, to change the order."
        icon: "keyboard"
    }

    Text {
        visible: !root.hasLayouts

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "Keyboard layouts are not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    // Drag a layout by its grip, or use the arrows, to change the order.
    SettingsReorderList {
        visible: root.hasLayouts && root.layouts.length > 0
        settings: root.settings
        width: root.width

        busy: root.layoutsBusy

        items: root.layouts.map((code, index) => {
            const notes = []

            if (index === 0)
                notes.push("Starts with the keyboard")

            if (code === root.layouts[root.inputManager.activeLayoutIndex])
                notes.push("In use now")

            return {
                key: code,
                title: root.inputManager.layoutTitle(code),
                subtitle: notes.join(" · "),
                icon: "keyboard"
            }
        })

        onMoveRequested: (code, toIndex) =>
            root.inputManager.moveKeyboardLayoutTo(code, toIndex)
        onRemoveRequested: code =>
            root.inputManager.removeKeyboardLayout(code)
    }

    // Dozens of layouts can be added: a dropdown, not a wall of buttons.
    // Picking one adds it at the end of the list.
    SettingsDropdown {
        visible: root.hasLayouts && root.addable.length > 0
        settings: root.settings

        title: "Add a layout"
        description: "Pick a layout to add it at the end of the list."
        icon: "keyboard"
        placeholder: "Choose a layout"

        enabled: !root.layoutsBusy

        options: root.addable.map(item => ({ value: item.code, label: item.name }))
        value: ""

        onValueEdited: code => root.inputManager.addKeyboardLayout(code)
    }

    Text {
        visible: root.hasLayouts && root.inputManager.layoutUpdateMessage.length > 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasLayouts ? root.inputManager.layoutUpdateMessage : ""

        color: root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    // =================================
    // TYPING
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Typing"
        icon: "text"
        description: "Only what you change here is sent to Hyprland. Everything else stays as your hyprland.lua says."
    }

    SettingsSlider {
        visible: root.hasOptions
        settings: root.settings

        title: "Repeat rate"
        icon: "repeat"
        description: "How many characters per second appear while a key is held."

        value: root.effective.repeatRate !== undefined ? root.effective.repeatRate : 25
        minimum: 1
        maximum: 100
        stepSize: 1
        unit: " /s"

        onValueEdited: nextValue =>
            root.inputOptionsManager.setOption("repeatRate", nextValue)
    }

    SettingsSlider {
        visible: root.hasOptions
        settings: root.settings

        title: "Repeat delay"
        icon: "timer"
        description: "How long a key is held before it starts repeating."

        value: root.effective.repeatDelay !== undefined ? root.effective.repeatDelay : 600
        minimum: 100
        maximum: 1000
        stepSize: 50
        unit: " ms"

        onValueEdited: nextValue =>
            root.inputOptionsManager.setOption("repeatDelay", nextValue)
    }

    SettingsToggle {
        visible: root.hasOptions
        settings: root.settings

        title: "Num Lock at start"
        icon: "keyboard"
        description: "Turn Num Lock on when the keyboard starts."

        value: root.effective.numlock === true

        onValueEdited: nextValue =>
            root.inputOptionsManager.setOption("numlock", nextValue)
    }

    SettingsChoice {
        visible: root.hasOptions
        settings: root.settings

        title: "Caps Lock key"
        icon: "keyboard"
        options: [
            { value: "normal", label: "Caps Lock" },
            { value: "escape", label: "Escape" },
            { value: "ctrl", label: "Ctrl" },
            { value: "off", label: "Nothing" }
        ]
        value: root.effective.capsLock || "normal"

        onValueEdited: nextValue =>
            root.inputOptionsManager.setOption("capsLock", nextValue)
    }

    SettingsChoice {
        visible: root.hasOptions
        settings: root.settings

        title: "Compose key"
        icon: "text"
        options: [
            { value: "off", label: "Off" },
            { value: "ralt", label: "Right Alt" },
            { value: "menu", label: "Menu key" },
            { value: "rctrl", label: "Right Ctrl" }
        ]
        value: root.effective.composeKey || "off"

        onValueEdited: nextValue =>
            root.inputOptionsManager.setOption("composeKey", nextValue)
    }

    SettingsChoice {
        visible: root.hasOptions
        settings: root.settings

        title: "Switch layout with"
        icon: "swap"
        options: [
            { value: "off", label: "No shortcut" },
            { value: "altshift", label: "Alt + Shift" },
            { value: "ctrlshift", label: "Ctrl + Shift" },
            { value: "winspace", label: "Super + Space" },
            { value: "caps", label: "Caps Lock" }
        ]
        value: root.effective.layoutSwitch || "off"

        onValueEdited: nextValue =>
            root.inputOptionsManager.setOption("layoutSwitch", nextValue)
    }

    Text {
        visible: root.hasOptions && root.inputOptionsManager.status.length > 0

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasOptions ? root.inputOptionsManager.status : ""

        color:
            root.hasOptions && root.inputOptionsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    SettingsButton {
        visible: root.hasOptions
        settings: root.settings

        label: "Reset typing options"
        icon: "reset"
        danger: true

        onClicked: root.inputOptionsManager.resetOptions(root.ownedOptions)
    }

    Text {
        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap

        text: "Layouts and typing options are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and again after a reload while DynoShell runs. To keep them without DynoShell running, add these two lines to hyprland.lua (pcall keeps a missing file from breaking the config):\n\npcall(dofile, \"" + root.configDirectory + "/input.lua\")\npcall(dofile, \"" + root.configDirectory + "/input-options.lua\")"

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 10
    }

    // =================================
    // SHORTCUTS
    // =================================

    SettingsSection {
        settings: root.settings
        heading: "Shortcuts"
        icon: "keyboard"
    }

    Text {
        visible: root.keybindingsManager === null

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "Shortcuts are not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    Loader {
        id: shortcutsLoader

        width: parent.width
        active: root.keybindingsManager !== null

        sourceComponent: KeybindingsPage {
            settings: root.settings
            keybindingsManager: root.keybindingsManager
            configDirectory: root.configDirectory
        }
    }
}
