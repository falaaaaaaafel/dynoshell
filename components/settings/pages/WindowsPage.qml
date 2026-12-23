import QtQuick
import ".."
import "../../data/InputSettings.js" as InputSettings
import "../../data/WindowOptions.js" as WindowOptions

// Settings > Windows (R53, R70): how Hyprland draws, places and handles
// windows. The rows of most tabs come from WindowOptions.js, the one list of
// the options (WindowOptionSections draws them); window rules and animations
// have their own tabs.
//
// Every control shows the value Hyprland has now. Only a value the person
// changes here is sent and kept; "Use my config" takes a tab's values away
// again and reloads Hyprland, so hyprland.lua decides.
Column {
    id: root

    required property var settings

    property var inputOptionsManager: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property var tabs: [{ id: "look", label: "Look" }, { id: "borders", label: "Borders" }, { id: "shadow", label: "Shadow & glow" }, { id: "blur", label: "Blur" }, { id: "layout", label: "Layout" }, { id: "moving", label: "Moving" }, { id: "behaviour", label: "Behaviour" }, { id: "groups", label: "Groups" }, { id: "rules", label: "Window rules" }, { id: "animations", label: "Window animations" }]
    property string currentTab: "look"

    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective: root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var values: root.hasOptions ? root.inputOptionsManager.values : ({})
    readonly property var rules: Array.isArray(root.values.windowRules) ? root.values.windowRules : []

    readonly property var animationOptions: ["windowAnimation", "workspaceAnimation", "animationSpeed"]

    // The rule being written in the Window rules tab (the app is typed in appField).
    property string draftAction: "float"
    property int draftWorkspace: 2
    property real draftOpacity: 0.9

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
        effective: root.effective
        context: root.hasOptions ? root.inputOptionsManager.colourContext : ({})
        animation: root.shell("windowAnimation", "hyprland")
        speed: root.shell("animationSpeed", 5)
    }

    // The rows of a tab from WindowOptions.js.
    component Sections: WindowOptionSections {
        visible: root.hasOptions
        settings: root.settings
        manager: root.inputOptionsManager
    }

    // Under the rows of a tab: what became of the last change, and the way
    // back to the person's own config.
    component TabEnd: Column {
        id: tabEnd

        // Not `label`: the search looks for things by that name.
        required property string words
        required property var keys

        // Buttons and words between the cards, not a row in one.
        readonly property bool boxedByItself: true

        readonly property int changed: root.hasOptions ? tabEnd.keys.filter(k => Object.prototype.hasOwnProperty.call(root.values, k)).length : 0

        width: parent ? parent.width : 400
        spacing: 14

        StatusLine {}

        SettingsButton {
            visible: root.hasOptions
            settings: root.settings
            label: tabEnd.words
            icon: "reset"
            danger: true
            enabled: tabEnd.changed > 0
            onClicked: root.inputOptionsManager.resetOptions(tabEnd.keys)
        }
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
            text: "Each control shows what Hyprland uses now. Only what you change here is kept; the rest stays as your hyprland.lua says. The arrow beside a changed row gives it back to your config."
        }

        Sections { tab: "look" }

        TabEnd {
            words: "Use my config for the look"
            keys: WindowOptions.keysOf("look")
        }
    }

    // =================================
    // BORDERS
    // =================================

    SettingsTabPane {
        tab: "borders"

        Stage { scene: "zoom" }

        Sections { tab: "borders" }

        TabEnd {
            words: "Use my config for borders"
            keys: WindowOptions.keysOf("borders")
        }
    }

    // =================================
    // SHADOW AND GLOW
    // =================================

    SettingsTabPane {
        tab: "shadow"

        Stage { scene: "zoom" }

        Sections { tab: "shadow" }

        SettingsMovedLink {
            settings: root.settings
            name: "DynoShell's own shadow"
            verb: "is set in"
            page: "appearance"
            tab: "shadows"
            target: "Shadow colour"
        }

        TabEnd {
            words: "Use my config for shadow and glow"
            keys: WindowOptions.keysOf("shadow")
        }
    }

    // =================================
    // BLUR
    // =================================

    SettingsTabPane {
        tab: "blur"

        Stage { scene: "zoom"; glassy: true }

        SettingsTabIntro {
            settings: root.settings
            text: "Blur is only seen through windows that are see-through. The picture shows both windows half clear."
        }

        Sections { tab: "blur" }

        TabEnd {
            words: "Use my config for blur"
            keys: WindowOptions.keysOf("blur")
        }
    }

    // =================================
    // LAYOUT
    // =================================

    SettingsTabPane {
        tab: "layout"

        Stage {}

        Sections { tab: "layout" }

        TabEnd {
            words: "Use my config for layout"
            keys: WindowOptions.keysOf("layout")
        }
    }

    // =================================
    // MOVING
    // =================================

    SettingsTabPane {
        tab: "moving"

        Stage { floating: true }

        Sections { tab: "moving" }

        TabEnd {
            words: "Use my config for moving"
            keys: WindowOptions.keysOf("moving")
        }
    }

    // =================================
    // BEHAVIOUR
    // =================================

    SettingsTabPane {
        tab: "behaviour"

        Stage {}

        Sections { tab: "behaviour" }

        SettingsMovedLink {
            settings: root.settings
            name: "Focus follows mouse"
            verb: "is set in"
            page: "pointer"
            tab: "mouse"
            target: "Focus follows mouse"
        }

        TabEnd {
            words: "Use my config for behaviour"
            keys: WindowOptions.keysOf("behaviour")
        }
    }

    // =================================
    // GROUPS
    // =================================

    SettingsTabPane {
        tab: "groups"

        Stage { scene: "zoom"; grouped: true }

        Sections { tab: "groups" }

        TabEnd {
            words: "Use my config for groups"
            keys: WindowOptions.keysOf("groups")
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

        TabEnd {
            words: "Use my config for animations"
            keys: root.animationOptions
        }
    }
}
