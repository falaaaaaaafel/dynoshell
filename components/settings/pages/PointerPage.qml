import QtQuick
import ".."

// Settings > Mouse & Touchpad. Every control reads the value Hyprland has
// now and, when changed, sends only that option (InputOptionsManager).
Column {
    id: root

    required property var settings

    // InputOptionsManager, or null when the window runs without it.
    property var inputOptionsManager: null
    property string configDirectory: ""

    width: parent ? parent.width : 400
    spacing: 14

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "mouse", label: "Mouse" }, { id: "touchpad", label: "Touchpad" }]
    property string currentTab: "mouse"

    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective:
        root.hasOptions ? root.inputOptionsManager.effective : ({})

    readonly property var mouseOptions: [
        "mouseSpeed", "mouseAcceleration", "mouseNaturalScroll", "mouseLeftHanded",
        "mouseScrollSpeed", "focusFollowsMouse"
    ]

    readonly property var touchpadOptions: [
        "touchpadTapToClick", "touchpadTapAndDrag", "touchpadNaturalScroll",
        "touchpadDisableWhileTyping", "touchpadScrollSpeed", "touchpadMiddleEmulation",
        "touchpadClickFingers"
    ]

    function number(key, fallback) {
        const v = root.effective[key]

        return typeof v === "number" ? v : fallback
    }

    Text {
        visible: !root.hasOptions

        width: parent.width
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: "Mouse and touchpad options are not available in this window."

        color: root.settings.popupColors.common.secondaryText

        font.family: root.settings.fontFamily
        font.pixelSize: 11
    }

    // =================================
    // MOUSE
    // =================================

    SettingsTabPane {
        tab: "mouse"

        SettingsTabIntro {
            settings: root.settings
            text: "Only what you change here is sent to Hyprland. Everything else stays as your hyprland.lua says."
        }

        SettingsSlider {
            visible: root.hasOptions
            settings: root.settings

            title: "Mouse speed"
            icon: "speed"
            description: "Left is slower, right is faster. Zero is Hyprland's normal speed."

            value: root.number("mouseSpeed", 0)
            minimum: -1
            maximum: 1
            stepSize: 0.1
            decimals: 1

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("mouseSpeed", nextValue)
        }

        SettingsChoice {
            visible: root.hasOptions
            settings: root.settings

            title: "Mouse acceleration"
            icon: "cursor"
            options: [
                { value: "adaptive", label: "Adaptive" },
                { value: "flat", label: "Flat (none)" }
            ]
            value: root.effective.mouseAcceleration || "adaptive"

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("mouseAcceleration", nextValue)
        }

        SettingsSlider {
            visible: root.hasOptions
            settings: root.settings

            title: "Mouse scroll speed"
            icon: "scroll"
            description: "How far one turn of the wheel scrolls."

            value: root.number("mouseScrollSpeed", 1)
            minimum: 0.1
            maximum: 5
            stepSize: 0.1
            decimals: 1
            unit: "x"

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("mouseScrollSpeed", nextValue)
        }

        SettingsToggle {
            visible: root.hasOptions
            settings: root.settings

            title: "Natural scrolling (mouse)"
            icon: "scroll"
            description: "Content follows the wheel, like on a phone."

            value: root.effective.mouseNaturalScroll === true

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("mouseNaturalScroll", nextValue)
        }

        SettingsToggle {
            visible: root.hasOptions
            settings: root.settings

            title: "Left-handed mouse"
            icon: "swap"
            description: "Swap the left and right buttons."

            value: root.effective.mouseLeftHanded === true

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("mouseLeftHanded", nextValue)
        }

        SettingsChoice {
            visible: root.hasOptions
            settings: root.settings

            title: "Focus follows mouse"
            icon: "focus"
            options: [
                { value: "0", label: "Click to focus" },
                { value: "1", label: "Follow the mouse" }
            ]
            value: String(root.number("focusFollowsMouse", 1))

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("focusFollowsMouse", Number(nextValue))
        }

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings

            label: "Reset mouse options"
            icon: "reset"
            danger: true

            onClicked: root.inputOptionsManager.resetOptions(root.mouseOptions)
        }

        // =================================
        // TOUCHPAD
        // =================================
    }

    SettingsTabPane {
        tab: "touchpad"

        SettingsToggle {
            visible: root.hasOptions
            settings: root.settings

            title: "Tap to click"
            icon: "touchpad"
            description: "Tap the touchpad instead of pressing it."

            value: root.effective.touchpadTapToClick === true

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("touchpadTapToClick", nextValue)
        }

        SettingsToggle {
            visible: root.hasOptions
            settings: root.settings

            title: "Tap and drag"
            icon: "cursor"
            description: "Tap, then touch again and slide to drag."

            value: root.effective.touchpadTapAndDrag === true

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("touchpadTapAndDrag", nextValue)
        }

        SettingsToggle {
            visible: root.hasOptions
            settings: root.settings

            title: "Natural scrolling (touchpad)"
            icon: "scroll"
            description: "Content follows your fingers, like on a phone."

            value: root.effective.touchpadNaturalScroll === true

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("touchpadNaturalScroll", nextValue)
        }

        SettingsToggle {
            visible: root.hasOptions
            settings: root.settings

            title: "Ignore touchpad while typing"
            icon: "keyboard"
            description: "Stops the cursor from jumping when a palm brushes the touchpad."

            value: root.effective.touchpadDisableWhileTyping === true

            onValueEdited: nextValue =>
                root.inputOptionsManager.setOption("touchpadDisableWhileTyping", nextValue)
        }

        // Less common touchpad options, folded away.
        SettingsExpander {
            visible: root.hasOptions
            settings: root.settings

            title: "More touchpad options"
            description: "Scroll speed, clicks by finger count and middle button."
            icon: "touchpad"

            SettingsSlider {
                visible: root.hasOptions
                settings: root.settings

                title: "Touchpad scroll speed"
                icon: "speed"
                value: root.number("touchpadScrollSpeed", 1)
                minimum: 0.1
                maximum: 5
                stepSize: 0.1
                decimals: 1
                unit: "x"

                onValueEdited: nextValue =>
                    root.inputOptionsManager.setOption("touchpadScrollSpeed", nextValue)
            }

            SettingsToggle {
                visible: root.hasOptions
                settings: root.settings

                title: "Click by number of fingers"
                icon: "touchpad"
                description: "Two fingers right-click and three fingers middle-click, instead of pressing in the corners."

                value: root.effective.touchpadClickFingers === true

                onValueEdited: nextValue =>
                    root.inputOptionsManager.setOption("touchpadClickFingers", nextValue)
            }

            SettingsToggle {
                visible: root.hasOptions
                settings: root.settings

                title: "Middle button emulation"
                icon: "mouse"
                description: "Press the left and right buttons together to middle-click."

                value: root.effective.touchpadMiddleEmulation === true

                onValueEdited: nextValue =>
                    root.inputOptionsManager.setOption("touchpadMiddleEmulation", nextValue)
            }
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

            label: "Reset touchpad options"
            icon: "reset"
            danger: true

            onClicked: root.inputOptionsManager.resetOptions(root.touchpadOptions)
        }

        Text {
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap

            text: "Options are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and again after a reload while DynoShell runs. To keep them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/input-options.lua\")  to hyprland.lua (pcall keeps a missing file from breaking the config). These options apply to every mouse and touchpad."

            color: root.settings.popupColors.common.secondaryText

            font.family: root.settings.fontFamily
            font.pixelSize: 10
        }
    }
}
