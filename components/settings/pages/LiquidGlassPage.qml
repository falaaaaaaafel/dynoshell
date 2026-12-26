import QtQuick
import ".."
import "../../data/HyprGlass.js" as HyprGlass
import "../../data/InputSettings.js" as InputSettings
import "../../data/LiquidGlass.js" as LiquidGlass
import "../../data/WindowOptions.js" as WindowOptions
import "../../data/WindowStyles.js" as WindowStyles

// Settings > Liquid Glass (R79): app windows as panes of glass. While it is on
// this page has their whole look, and Settings > Window Look rests.
WindowPage {
    id: root

    readonly property var tabs: [{ id: "glass", label: "Glass" }, { id: "look", label: "Gaps & corners" }, { id: "borders", label: "Borders" }, { id: "shadow", label: "Shadow & glow" }, { id: "apps", label: "Apps" }]
    property string currentTab: "glass"

    required property var preferences
    property var titleBarManager: null
    property var hyprGlassManager: null

    watchesOpen: root.visible && root.currentTab === "apps"

    readonly property string stored: root.preferences.liquidGlassJson
    readonly property var state: LiquidGlass.parse(root.stored)
    readonly property var rules: root.values.windowRules || []

    // Why the glass rests, in words, or "".
    readonly property string resting: !root.state.on ? ""
        : root.settings.highContrast ? "Windows stay solid while Text contrast is High (Accessibility)."
        : root.preferences.lowResourceMode ? "Windows stay solid while Low resource mode is on (Accessibility)."
        : root.hasOptions && root.inputOptionsManager.liquidResting ? "Windows stay solid until the computer is plugged in again."
        : root.hasOptions && LiquidGlass.noBlur(root.inputOptionsManager.modeManager !== null ? root.inputOptionsManager.modeManager.overrides : {}) ? "Windows stay solid until Gaming or Power saver ends."
        : ""

    // What HyprGlass is doing (HyprGlassManager.qml), and whether the glass here is
    // the plugin's. Without it, it is Hyprland's own.
    readonly property string phase: root.hyprGlassManager !== null ? root.hyprGlassManager.phase : "missing"
    readonly property bool plugged: !root.state.builtin && (root.phase === "on" || root.phase === "loading")

    // Installed or updated while DynoShell ran.
    Component.onCompleted: if (root.hyprGlassManager !== null) root.hyprGlassManager.look()

    // Hyprland's acrylic blur came with 0.57.
    readonly property string missing: root.hasOptions ? WindowOptions.missing(WindowOptions.option("blurKind"), root.inputOptionsManager.hyprInfo) : ""

    function store(text) {
        root.preferences.liquidGlassJson = text
    }

    // What the rows of Window Look ask of InputOptionsManager, for the look that is kept here.
    QtObject {
        id: look

        readonly property var state: root.state
        readonly property var values: Object.assign({ animations: look.state.turning }, look.state.look)
        readonly property var effective: InputSettings.effective(LiquidGlass.lookOf(look.state), {})
        // For the picture at the top.
        readonly property var pictured: root.plugged ? Object.assign({}, look.effective, HyprGlass.blurOf(HyprGlass.valuesOf(look.state.pane, root.settings.isDarkAppearance))) : look.effective
        readonly property var hyprInfo: root.hasOptions ? root.inputOptionsManager.hyprInfo : null
        readonly property var colourContext: root.hasOptions ? root.inputOptionsManager.colourContext : ({})
        readonly property var liveAnimations: ({})

        function setOption(key, value) {
            root.store(LiquidGlass.withValue(root.stored, key, value))
        }

        function resetOption(key) {
            root.store(LiquidGlass.withValue(root.stored, key, undefined))
        }

        function setBlock(key, value) {
            root.store(LiquidGlass.withTurning(root.stored, value))
        }
    }

    component Row: WindowOptionRow {
        required property var modelData

        settings: root.settings
        manager: look
        option: WindowOptions.option(modelData)
        undoWords: "Back to the default"
        visible: usable
    }

    component Rows: WindowOptionSections {
        visible: root.hasOptions
        settings: root.settings
        manager: look
        onlyInUse: true
        undoWords: "Back to the default"
    }

    component Turning: LivingColours {
        visible: root.hasOptions
        settings: root.settings
        manager: look
        plainWords: "As usual"
        onlyInUse: true
    }

    component Stage: WindowPageStage {
        page: root
        effective: look.pictured
    }

    // Under the rows of a tab: what became of the last change, and the way back.
    component End: Column {
        id: end

        // Not `label`: the search looks for things by that name.
        required property string words
        required property var keys
        property var leaves: []
        // The changes over a preset of HyprGlass too.
        property bool pane: false

        readonly property bool boxedByItself: true

        width: parent ? parent.width : 400
        spacing: 14

        WindowStatusLine { page: root }

        SettingsButton {
            settings: root.settings
            label: end.words
            icon: "reset"
            danger: true
            enabled: LiquidGlass.changed(root.state, end.keys, end.leaves) > 0 || end.pane && LiquidGlass.currentPreset(root.state) === "own"
            onClicked: {
                const text = LiquidGlass.without(root.stored, end.keys, end.leaves)

                root.store(end.pane ? LiquidGlass.withoutPane(text, HyprGlass.OPTIONS.map(o => o.key)) : text)
            }
        }
    }

    // =================================
    // GLASS
    // =================================

    SettingsTabPane {
        tab: "glass"

        Stage { scene: "zoom" }

        SettingsBanner {
            objectName: "hyprGlassBanner"
            settings: root.settings
            visible: root.state.on && !root.state.builtin && root.hyprGlassManager !== null && ["waiting", "loading", "missing", "problem"].indexOf(root.phase) >= 0
            tone: root.phase === "problem" ? "warning" : "info"
            icon: root.phase === "problem" ? "warning" : "layers"
            heading: root.phase === "problem" ? "HyprGlass is not running"
                : root.phase === "missing" ? "There is an even better glass"
                : root.phase === "loading" ? "Starting HyprGlass" : "HyprGlass starts at your next login"
            detail: root.phase === "problem" ? root.hyprGlassManager.problem + " Until then you see Hyprland's own glass."
                : root.phase === "missing" ? "HyprGlass, a plugin for Hyprland, bends the light like real glass and has presets of its own. Install it in a terminal with \"hyprpm add https://github.com/hyprnux/hyprglass\"; DynoShell does the rest. Until then you see Hyprland's own glass."
                : root.phase === "loading" ? "Hyprland reads its config again. The screen may blink once."
                : "Until then you see Hyprland's own glass. When you start it now, the screen may blink once."
            busy: root.phase === "loading"
            actionLabel: root.phase === "missing" ? "" : root.phase === "problem" ? "Try again" : "Start it now"
            secondaryLabel: root.phase === "missing" ? "Look again" : ""
            onActionClicked: root.hyprGlassManager.load()
            onSecondaryClicked: root.hyprGlassManager.look()
        }

        Column {
            width: parent.width

            SettingsToggle {
                settings: root.settings
                enabled: root.hasOptions
                title: "Liquid glass for windows"
                icon: "layers"
                description: "App windows as panes of glass over your desktop. It sets their whole look; what you chose in Window Look is kept for when it is off."
                value: root.state.on
                onValueEdited: next => root.store(LiquidGlass.withFlag(root.stored, "on", next))
            }

            SettingsToggle {
                settings: root.settings
                enabled: root.state.on
                title: "Solid windows on battery power"
                icon: "battery"
                description: "Rests the glass while the computer is unplugged."
                value: root.state.battery
                onValueEdited: next => root.store(LiquidGlass.withFlag(root.stored, "battery", next))
            }

            SettingsChoice {
                settings: root.settings
                enabled: root.state.on
                title: "Whose glass"
                icon: "layers"
                description: "HyprGlass bends the light best. Hyprland's own is less work for the graphics card."
                options: [{ value: "hyprglass", label: "HyprGlass" }, { value: "hyprland", label: "Hyprland" }]
                value: root.state.builtin ? "hyprland" : "hyprglass"
                onValueEdited: next => root.store(LiquidGlass.withFlag(root.stored, "builtin", next === "hyprland"))
            }
        }

        SettingsHint {
            settings: root.settings
            visible: text !== ""
            text: root.resting !== "" ? root.resting
                : !root.plugged && root.missing !== "" ? "The bending rim needs Hyprland 0.57 or newer. Until then windows are see-through with a plain blur."
                : ""
        }

        HyprGlassOptions {
            visible: root.plugged
            settings: root.settings
            stored: root.stored
            look: look
            onEdited: text => root.store(text)
        }

        End {
            visible: root.plugged
            words: "The preset as it comes"
            keys: LiquidGlass.OPACITY
            pane: true
        }

        SettingsSection {
            visible: !root.plugged
            settings: root.settings
            heading: "Kinds of glass"
            icon: "appearance"
            description: "One click sets everything on this tab. Gaps, borders and shadows stay."
        }

        Flow {
            id: glasses

            visible: !root.plugged

            // As many equal tiles as fit, so the right edge lines up.
            readonly property int perRow: Math.max(2, Math.floor((glasses.width + glasses.spacing) / 166))

            // Pictures between the cards, not a row in one.
            readonly property bool boxedByItself: true

            width: parent.width
            spacing: 8

            Repeater {
                model: LiquidGlass.LOOKS

                StyleTile {
                    required property var modelData

                    width: Math.floor((glasses.width - glasses.spacing * (glasses.perRow - 1)) / glasses.perRow)
                    settings: root.settings
                    context: look.colourContext
                    look: WindowStyles.picture(LiquidGlass.lookWith(root.state, modelData.id))
                    name: modelData.label
                    words: modelData.help
                    selected: LiquidGlass.currentLook(root.state) === modelData.id
                    onPicked: root.store(LiquidGlass.withFlag(LiquidGlass.withLook(root.stored, modelData.id), "on", true))
                }
            }
        }

        SettingsSection {
            visible: !root.plugged
            settings: root.settings
            heading: "The glass"
            icon: "opacity"
        }

        Column {
            visible: !root.plugged
            width: parent.width

            Repeater {
                model: LiquidGlass.MAIN

                Row {}
            }
        }

        SettingsExpander {
            visible: !root.plugged
            settings: root.settings
            title: "More about the glass"
            icon: "opacity"
            description: LiquidGlass.MORE.length + " more settings"

            Repeater {
                model: LiquidGlass.MORE

                Row {}
            }
        }

        End {
            visible: !root.plugged
            words: "Regular glass again"
            keys: LiquidGlass.GLASS
        }
    }

    // =================================
    // GAPS AND CORNERS
    // =================================

    SettingsTabPane {
        tab: "look"

        Stage {}

        Rows {
            tab: "look"
            // On the Glass tab.
            without: ["opacity"]
        }

        WindowFadeSettings {
            settings: root.settings
            preferences: root.preferences
            manager: root.titleBarManager
            onlyInUse: true
        }

        End {
            words: "Usual gaps and corners again"
            keys: WindowOptions.keysOf("look").filter(key => LiquidGlass.GLASS.indexOf(key) < 0)
        }
    }

    // =================================
    // BORDERS
    // =================================

    SettingsTabPane {
        tab: "borders"

        Stage { scene: "zoom" }

        Rows { tab: "borders" }

        Turning {
            leafId: "borderangle"
            gradient: look.effective.borderActive
        }

        End {
            words: "Usual borders again"
            keys: WindowOptions.keysOf("borders")
            leaves: ["borderangle"]
        }
    }

    // =================================
    // SHADOW AND GLOW
    // =================================

    SettingsTabPane {
        tab: "shadow"

        Stage { scene: "zoom" }

        Rows { tab: "shadow" }

        Turning {
            leafId: "shadowangle"
            gradient: look.effective.shadowColours
        }

        Turning {
            leafId: "glowangle"
            gradient: look.effective.glowColours
        }

        End {
            words: "Usual shadow and glow again"
            keys: WindowOptions.keysOf("shadow")
            leaves: ["shadowangle", "glowangle"]
        }
    }

    // =================================
    // APPS
    // =================================

    SettingsTabPane {
        tab: "apps"

        SettingsSection {
            settings: root.settings
            heading: "Solid apps"
            icon: "apps"
            description: "For films, photos and games. The same choice stands in App Rules as \"No Liquid glass\"."
        }

        AppChoiceList {
            visible: root.hasOptions
            settings: root.settings
            openClasses: root.hasOptions ? root.inputOptionsManager.openApps.map(a => a.app) : []
            named: LiquidGlass.solidApps(root.rules)
            choices: LiquidGlass.APP_CHOICES
            usual: "glass"
            choiceFor: app => LiquidGlass.appChoice(root.rules, app)
            onPicked: (app, value) => root.inputOptionsManager.setBlock("windowRules", LiquidGlass.withApp(root.rules, app, value))
        }

        WindowStatusLine { page: root }
    }
}
