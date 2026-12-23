import QtQuick
import ".."
import "../../data/InputSettings.js" as InputSettings
import "../../data/WindowOptions.js" as WindowOptions

// Settings > Windows (R53): how Hyprland draws and places windows, in four
// tabs: Look, Layout & behaviour, Window rules and Window animations.
//
// Every control shows the value Hyprland has now (read with getoption). Only
// a value the person changes here is sent and kept; "Use my config" takes
// the tab's values away again and reloads Hyprland, so hyprland.lua decides.
Column {
    id: root

    required property var settings

    property var inputOptionsManager: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property var tabs: [{ id: "look", label: "Look" }, { id: "layout", label: "Layout & behaviour" }, { id: "rules", label: "Window rules" }, { id: "animations", label: "Window animations" }]
    property string currentTab: "look"

    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective: root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var values: root.hasOptions ? root.inputOptionsManager.values : ({})
    readonly property var rules: Array.isArray(root.values.windowRules) ? root.values.windowRules : []

    readonly property var lookOptions: ["gapsIn", "gapsOut", "borderSize", "rounding", "borderAccent", "windowBlur", "windowShadow", "dimInactive", "dimStrength", "inactiveOpacity"]
    readonly property var layoutOptions: ["windowLayout", "dwindlePreserveSplit", "dwindleSmartSplit", "dwindleForceSplit", "masterNewStatus", "masterOrientation", "masterSize", "focusOnActivate", "resizeOnBorder", "snapFloating"]
    readonly property var animationOptions: ["windowAnimation", "workspaceAnimation", "animationSpeed"]

    // The rule being written in the Window rules tab (the app is typed in appField).
    property string draftAction: "float"
    property int draftWorkspace: 2
    property real draftOpacity: 0.9

    function number(key, fallback) {
        const v = root.effective[key]
        return typeof v === "number" ? v : fallback
    }

    // How far a slider goes: what the running Hyprland allows (its rounding
    // limit is 20 px up to 0.56 and 100 px from 0.57).
    readonly property var hyprInfo: root.hasOptions ? root.inputOptionsManager.hyprInfo : null

    function most(key) {
        return WindowOptions.sliderMax(WindowOptions.option(key), root.hyprInfo, root.effective[key])
    }

    // The layouts, with a Lua layout of the person's own config when Hyprland uses one.
    readonly property var layouts: {
        const known = [{ value: "dwindle", label: "Dwindle" }, { value: "master", label: "Master" },
                       { value: "scrolling", label: "Scrolling" }, { value: "monocle", label: "Monocle" }]
        const now = root.effective.windowLayout || "dwindle"
        return known.some(l => l.value === now) ? known : known.concat([{ value: now, label: now }])
    }

    readonly property var layoutWords: ({
        dwindle: "Dwindle: each new window splits the space of the focused one.",
        master: "Master: one big window, the others stacked beside it.",
        scrolling: "Scrolling: windows stand in columns on a long strip that scrolls sideways.",
        monocle: "Monocle: every window fills the screen, one behind the other."
    })

    function shell(key, fallback) {
        const v = root.values[key]
        return v !== undefined ? v : fallback
    }

    function set(key, value) {
        root.inputOptionsManager.setOption(key, value)
    }

    function addRule() {
        const rule = { app: appField.typedText.trim(), action: root.draftAction }
        if (rule.action === "workspace") rule.value = root.draftWorkspace
        if (rule.action === "opacity") rule.value = root.draftOpacity
        if (InputSettings.cleanRule(rule) === null)
            return false
        root.inputOptionsManager.setWindowRules(root.rules.concat([rule]))
        appField.clear()
        return true
    }

    function removeRule(index) {
        root.inputOptionsManager.setWindowRules(root.rules.filter((r, i) => i !== index))
    }

    // The words under the status of the last change.
    component StatusLine: Text {
        visible: root.hasOptions && root.inputOptionsManager.status.length > 0

        width: parent ? parent.width : 400
        textFormat: Text.PlainText
        wrapMode: Text.WordWrap
        text: root.hasOptions ? root.inputOptionsManager.status : ""

        color:
            root.hasOptions && root.inputOptionsManager.statusIsError
            ? root.settings.popupColors.common.error
            : root.settings.popupColors.common.accent

        font.family: root.settings.fontFamily
        font.pixelSize: root.settings.textSize(11)
        font.weight: root.settings.normalFontWeight

        readonly property bool boxedByItself: true
    }

    // The same picture on each tab, each showing what its tab sets.
    component Stage: WindowStage {
        settings: root.settings
        gapsIn: root.number("gapsIn", 5)
        gapsOut: root.number("gapsOut", 20)
        borderSize: root.number("borderSize", 1)
        rounding: root.number("rounding", 0)
        accentBorder: root.values.borderAccent === true
        dim: root.effective.dimInactive === true
        dimStrength: root.number("dimStrength", 0.5)
        inactiveOpacity: root.number("inactiveOpacity", 1)
        layout: root.effective.windowLayout === "master" ? "master" : "dwindle"
        masterOrientation: root.effective.masterOrientation || "left"
        masterSize: root.number("masterSize", 0.55)
        animation: root.shell("windowAnimation", "hyprland")
        speed: root.shell("animationSpeed", 5)
    }

    SettingsTabIntro {
        settings: root.settings
        visible: !root.hasOptions
        text: "Window settings need DynoShell's Hyprland options service, which is not running in this window."
    }

    // =================================
    // LOOK
    // =================================

    SettingsTabPane {
        tab: "look"

        Stage {}

        SettingsTabIntro {
            settings: root.settings
            text: "Each control shows what Hyprland uses now. Only what you change here is kept; the rest stays as your hyprland.lua says."
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Spacing and edges"
            icon: "spacing"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsSlider {
                settings: root.settings
                title: "Gaps between windows"
                icon: "spacing"
                value: root.number("gapsIn", 5)
                minimum: 0
                maximum: root.most("gapsIn")
                stepSize: 1
                unit: " px"
                onValueEdited: next => root.set("gapsIn", Math.round(next))
            }

            SettingsSlider {
                settings: root.settings
                title: "Gaps at the screen edge"
                icon: "size"
                value: root.number("gapsOut", 20)
                minimum: 0
                maximum: root.most("gapsOut")
                stepSize: 1
                unit: " px"
                onValueEdited: next => root.set("gapsOut", Math.round(next))
            }

            SettingsSlider {
                settings: root.settings
                title: "Border width"
                icon: "size"
                value: root.number("borderSize", 1)
                minimum: 0
                maximum: 20
                stepSize: 1
                unit: " px"
                onValueEdited: next => root.set("borderSize", Math.round(next))
            }

            SettingsSlider {
                settings: root.settings
                title: "Rounded corners"
                icon: "appearance"
                value: root.number("rounding", 0)
                minimum: 0
                maximum: root.most("rounding")
                stepSize: 1
                unit: " px"
                onValueEdited: next => root.set("rounding", Math.round(next))
            }

            SettingsToggle {
                settings: root.settings
                title: "Accent colour border"
                icon: "palette"
                description: "The focused window's border takes DynoShell's accent colour and follows it."
                value: root.values.borderAccent === true
                onValueEdited: next => {
                    if (next)
                        root.set("borderAccent", true)
                    else
                        root.inputOptionsManager.resetOption("borderAccent")
                }
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Effects"
            icon: "eye"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsToggle {
                settings: root.settings
                title: "Blur behind windows"
                icon: "eye"
                description: "Only seen through windows that are see-through. Off is lighter on the graphics card."
                value: root.effective.windowBlur !== false
                onValueEdited: next => root.set("windowBlur", next)
            }

            SettingsToggle {
                settings: root.settings
                title: "Window shadows"
                icon: "eye"
                value: root.effective.windowShadow !== false
                onValueEdited: next => root.set("windowShadow", next)
            }

            SettingsToggle {
                settings: root.settings
                title: "Dim windows without focus"
                icon: "moon"
                value: root.effective.dimInactive === true
                onValueEdited: next => root.set("dimInactive", next)
            }

            SettingsSlider {
                settings: root.settings
                enabled: root.effective.dimInactive === true
                title: "Dimming"
                icon: "moon"
                value: Math.round(root.number("dimStrength", 0.5) * 100)
                minimum: 5
                maximum: 90
                stepSize: 5
                unit: " %"
                onValueEdited: next => root.set("dimStrength", Math.round(next) / 100)
            }

            SettingsSlider {
                settings: root.settings
                title: "Opacity of windows without focus"
                icon: "eye"
                value: Math.round(root.number("inactiveOpacity", 1) * 100)
                minimum: 30
                maximum: 100
                stepSize: 5
                unit: " %"
                onValueEdited: next => root.set("inactiveOpacity", Math.round(next) / 100)
            }
        }

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings
            label: "Use my config for the look"
            icon: "reset"
            danger: true
            onClicked: root.inputOptionsManager.resetOptions(root.lookOptions)
        }
    }

    // =================================
    // LAYOUT & BEHAVIOUR
    // =================================

    SettingsTabPane {
        tab: "layout"

        Stage {}

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Tiling"
            icon: "windows"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsChoice {
                settings: root.settings
                title: "Layout"
                icon: "windows"
                description: root.layoutWords[root.effective.windowLayout] || "A layout from your own Hyprland config."
                options: root.layouts
                value: root.effective.windowLayout || "dwindle"
                onValueEdited: next => root.set("windowLayout", next)
            }

            SettingsToggle {
                settings: root.settings
                enabled: root.effective.windowLayout === "dwindle"
                title: "Keep the split direction"
                icon: "windows"
                description: "A split stays side by side or stacked even when the window changes size."
                value: root.effective.dwindlePreserveSplit === true
                onValueEdited: next => root.set("dwindlePreserveSplit", next)
            }

            SettingsToggle {
                settings: root.settings
                enabled: root.effective.windowLayout === "dwindle"
                title: "Split where the mouse is"
                icon: "cursor"
                description: "A new window opens on the side of the focused window the pointer is on."
                value: root.effective.dwindleSmartSplit === true
                onValueEdited: next => root.set("dwindleSmartSplit", next)
            }

            SettingsChoice {
                settings: root.settings
                enabled: root.effective.windowLayout === "dwindle"
                title: "New windows open"
                icon: "windows"
                options: [{ value: "0", label: "Where the mouse is" }, { value: "1", label: "Left or top" }, { value: "2", label: "Right or bottom" }]
                value: String(root.number("dwindleForceSplit", 0))
                onValueEdited: next => root.set("dwindleForceSplit", Number(next))
            }

            SettingsChoice {
                settings: root.settings
                enabled: root.effective.windowLayout === "master"
                title: "Big window side"
                icon: "windows"
                options: [{ value: "left", label: "Left" }, { value: "right", label: "Right" }, { value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }, { value: "center", label: "Centre" }]
                value: root.effective.masterOrientation || "left"
                onValueEdited: next => root.set("masterOrientation", next)
            }

            SettingsSlider {
                settings: root.settings
                enabled: root.effective.windowLayout === "master"
                title: "Big window size"
                icon: "size"
                value: Math.round(root.number("masterSize", 0.55) * 100)
                minimum: 20
                maximum: 80
                stepSize: 5
                unit: " %"
                onValueEdited: next => root.set("masterSize", Math.round(next) / 100)
            }

            SettingsChoice {
                settings: root.settings
                enabled: root.effective.windowLayout === "master"
                title: "A new window becomes"
                icon: "windows"
                options: [{ value: "slave", label: "One of the stack" }, { value: "master", label: "The big window" }, { value: "inherit", label: "Like the focused one" }]
                value: root.effective.masterNewStatus || "slave"
                onValueEdited: next => root.set("masterNewStatus", next)
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Behaviour"
            icon: "cursor"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsToggle {
                settings: root.settings
                title: "Focus a window that asks for it"
                icon: "eye"
                description: "For example a browser that opens a link from another app."
                value: root.effective.focusOnActivate === true
                onValueEdited: next => root.set("focusOnActivate", next)
            }

            SettingsToggle {
                settings: root.settings
                title: "Resize by dragging the border"
                icon: "size"
                value: root.effective.resizeOnBorder === true
                onValueEdited: next => root.set("resizeOnBorder", next)
            }

            SettingsToggle {
                settings: root.settings
                title: "Snap floating windows"
                icon: "windows"
                description: "A floating window snaps to the screen edge and to other windows near it."
                value: root.effective.snapFloating === true
                onValueEdited: next => root.set("snapFloating", next)
            }
        }

        SettingsMovedLink {
            settings: root.settings
            name: "Focus follows mouse"
            verb: "is set in"
            page: "pointer"
            tab: "mouse"
            target: "Focus follows mouse"
        }

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings
            label: "Use my config for layout"
            icon: "reset"
            danger: true
            onClicked: root.inputOptionsManager.resetOptions(root.layoutOptions)
        }
    }

    // =================================
    // WINDOW RULES
    // =================================

    SettingsTabPane {
        tab: "rules"

        Stage { floating: root.rules.some(r => r.action === "float" || r.action === "center") }

        SettingsTabIntro {
            settings: root.settings
            text: "Simple rules for one app at a time. The app is its window class, as \"hyprctl clients\" shows it (for example firefox or org.gnome.Nautilus). A rule counts for windows opened after it."
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: root.rules.length === 0 ? "No rules yet" : "Your rules"
            icon: "windows"
        }

        Column {
            visible: root.hasOptions && root.rules.length > 0
            width: parent.width

            Repeater {
                model: root.rules

                SettingsListRow {
                    id: ruleRow

                    required property var modelData
                    required property int index

                    settings: root.settings
                    title: modelData.app
                    subtitle: InputSettings.ruleLabel(modelData)
                    actions: [{ id: "remove", label: "Remove", danger: true }]

                    onActionTriggered: actionId => root.removeRule(ruleRow.index)
                }
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Add a rule"
            icon: "layers"
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsTextField {
                id: appField

                settings: root.settings
                title: "App (window class)"
                icon: "windows"
                placeholder: "firefox"
                maximumLength: 64
                draft: true
                value: ""
                problem: appField.typedText.trim() !== "" && !InputSettings.validAppClass(appField.typedText.trim()) ? "Letters, numbers, dots, dashes and underscores only." : ""
                onAccepted: root.addRule()
            }

            SettingsDropdown {
                settings: root.settings
                title: "What happens"
                icon: "windows"
                options: [
                    { value: "float", label: "Open floating" },
                    { value: "center", label: "Open floating in the centre" },
                    { value: "workspace", label: "Open on a workspace" },
                    { value: "opacity", label: "See-through" },
                    { value: "pin", label: "Float on every workspace" },
                    { value: "no-blur", label: "No blur behind it" }
                ]
                value: root.draftAction
                onValueEdited: next => root.draftAction = next
            }

            SettingsSlider {
                settings: root.settings
                enabled: root.draftAction === "workspace"
                title: "Workspace"
                icon: "windows"
                value: root.draftWorkspace
                minimum: 1
                maximum: 10
                stepSize: 1
                unit: ""
                onValueEdited: next => root.draftWorkspace = Math.round(next)
            }

            SettingsSlider {
                settings: root.settings
                enabled: root.draftAction === "opacity"
                title: "Opacity"
                icon: "eye"
                value: Math.round(root.draftOpacity * 100)
                minimum: 30
                maximum: 100
                stepSize: 5
                unit: " %"
                onValueEdited: next => root.draftOpacity = Math.round(next) / 100
            }
        }

        Row {
            visible: root.hasOptions
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Add rule"
                icon: "layers"
                prominent: true
                enabled: InputSettings.validAppClass(appField.typedText.trim()) && root.rules.length < InputSettings.MAX_RULES
                onClicked: root.addRule()
            }

            SettingsButton {
                settings: root.settings
                visible: root.rules.length > 0
                label: "Remove all rules"
                icon: "reset"
                danger: true
                onClicked: root.inputOptionsManager.setWindowRules([])
            }
        }

        StatusLine {}
    }

    // =================================
    // WINDOW ANIMATIONS
    // =================================

    SettingsTabPane {
        tab: "animations"

        Stage {}

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Animations"
            icon: "animation"
            description: "\"As in my config\" leaves Hyprland's own animation alone."
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            SettingsDropdown {
                settings: root.settings
                title: "Windows open and close"
                icon: "windows"
                options: [
                    { value: "hyprland", label: "As in my config" },
                    { value: "popin", label: "Pop in" },
                    { value: "slide", label: "Slide" },
                    { value: "gnomed", label: "Unfold" },
                    { value: "fade", label: "Fade" },
                    { value: "off", label: "No animation" }
                ]
                value: root.shell("windowAnimation", "hyprland")
                onValueEdited: next => {
                    if (next === "hyprland")
                        root.inputOptionsManager.resetOption("windowAnimation")
                    else
                        root.set("windowAnimation", next)
                }
            }

            SettingsDropdown {
                settings: root.settings
                title: "Workspace switch"
                icon: "windows"
                options: [
                    { value: "hyprland", label: "As in my config" },
                    { value: "slide", label: "Slide sideways" },
                    { value: "slidevert", label: "Slide up and down" },
                    { value: "fade", label: "Fade" },
                    { value: "off", label: "No animation" }
                ]
                value: root.shell("workspaceAnimation", "hyprland")
                onValueEdited: next => {
                    if (next === "hyprland")
                        root.inputOptionsManager.resetOption("workspaceAnimation")
                    else
                        root.set("workspaceAnimation", next)
                }
            }

            SettingsSlider {
                settings: root.settings
                title: "Window animation speed"
                icon: "timer"
                description: "Higher is slower (Hyprland's speed, in tenths of a second)."
                value: root.shell("animationSpeed", 5)
                minimum: 1
                maximum: 20
                stepSize: 1
                unit: ""
                onValueEdited: next => root.set("animationSpeed", Math.round(next))
            }
        }

        SettingsMovedLink {
            settings: root.settings
            name: "The Island's own animations"
            verb: "are set in"
            page: "appearance"
            tab: "motion"
        }

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings
            label: "Use my config for animations"
            icon: "reset"
            danger: true
            onClicked: root.inputOptionsManager.resetOptions(root.animationOptions)
        }
    }
}
