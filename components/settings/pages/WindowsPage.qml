import QtQuick
import ".."
import "../../data/WindowAnimations.js" as WindowAnimations
import "../../data/WindowOptions.js" as WindowOptions
import "../../data/WindowPlaces.js" as WindowPlaces

// Settings > Windows (R53, R70): how Hyprland draws, places and handles
// windows. The rows of most tabs come from WindowOptions.js, the one list of
// the options (WindowOptionSections draws them); rules for windows and panels
// (WindowRuleList) and animations have their own tabs.
//
// Every control shows the value Hyprland has now. Only a value the person
// changes here is sent and kept; "Use my config" takes a tab's values away
// again and reloads Hyprland, so hyprland.lua decides.
Column {
    id: root

    required property var settings

    property var inputOptionsManager: null
    property var keybindingsManager: null

    width: parent ? parent.width : 400
    spacing: 14

    readonly property var tabs: [{ id: "styles", label: "Styles" }, { id: "look", label: "Look" }, { id: "borders", label: "Borders" }, { id: "shadow", label: "Shadow & glow" }, { id: "blur", label: "Blur" }, { id: "layout", label: "Layout" }, { id: "moving", label: "Moving" }, { id: "behaviour", label: "Behaviour" }, { id: "groups", label: "Groups" }, { id: "workspaces", label: "Workspaces" }, { id: "rules", label: "Rules" }, { id: "panels", label: "Panels" }, { id: "animations", label: "Animations" }, { id: "shortcuts", label: "Shortcuts" }, { id: "automatic", label: "Automatic" }]
    property string currentTab: "styles"

    readonly property bool hasOptions: root.inputOptionsManager !== null
    readonly property var effective: root.hasOptions ? root.inputOptionsManager.effective : ({})
    readonly property var values: root.hasOptions ? root.inputOptionsManager.values : ({})
    readonly property var ownCurves: root.values.curves || []

    readonly property var animationKeys: ["windowAnimation", "workspaceAnimation", "animationSpeed", "animationCurve", "animations", "curves"]

    readonly property var chosenCurve: WindowAnimations.curveOf(root.shell("animationCurve", "dynoshell"), root.ownCurves)

    // The curve that is folded out in the Animations tab.
    property int openCurve: -1

    // The lists of open apps and panels, and the animations Hyprland has now,
    // are only read while a tab shows them.
    Binding {
        target: root.inputOptionsManager
        when: root.inputOptionsManager !== null
        property: "watchOpen"
        value: root.visible && ["borders", "shadow", "workspaces", "rules", "panels", "animations"].indexOf(root.currentTab) >= 0
    }

    Component.onDestruction: {
        if (root.inputOptionsManager)
            root.inputOptionsManager.watchOpen = false
    }

    // The time and the curve belong to the two styles above them. Hyprland's
    // own animations keep theirs.
    readonly property bool animates: ["windowAnimation", "workspaceAnimation"].some(key => ["hyprland", "off"].indexOf(root.shell(key, "hyprland")) < 0)
    readonly property string animatesHint: "Choose how windows or workspaces move first (above)."

    function shell(key, fallback) {
        const v = root.values[key]
        return v !== undefined ? v : fallback
    }

    function set(key, value) {
        root.inputOptionsManager.setOption(key, value)
    }

    function setCurves(next) {
        root.inputOptionsManager.setBlock("curves", next)
    }

    function addCurve(type) {
        root.openCurve = root.ownCurves.length
        root.setCurves(root.ownCurves.concat([WindowAnimations.newCurve(root.ownCurves, type, WindowAnimations.curveOf(root.shell("animationCurve", "dynoshell"), root.ownCurves))]))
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
        curve: WindowAnimations.curveOf(root.shell("animationCurve", "dynoshell"), root.ownCurves) || WindowAnimations.curveOf("dynoshell", [])
    }

    // The rows of a tab from WindowOptions.js.
    component Sections: WindowOptionSections {
        visible: root.hasOptions
        settings: root.settings
        manager: root.inputOptionsManager
    }

    // The rules for windows or panels.
    component Rules: WindowRuleList {
        visible: root.hasOptions
        settings: root.settings
        manager: root.inputOptionsManager
    }

    // The colours of the border, shadow or glow that turn.
    component Turning: LivingColours {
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
        // Animations (WindowAnimations.js) that stand on the tab too.
        property var leaves: []

        // Buttons and words between the cards, not a row in one.
        readonly property bool boxedByItself: true

        readonly property var changedLeaves: tabEnd.leaves.filter(leaf => root.values.animations !== undefined && root.values.animations[leaf] !== undefined)
        readonly property int changed: root.hasOptions ? tabEnd.keys.filter(k => Object.prototype.hasOwnProperty.call(root.values, k)).length + tabEnd.changedLeaves.length : 0

        function reset() {
            if (tabEnd.changedLeaves.length > 0) {
                const all = Object.assign({}, root.values.animations)
                tabEnd.changedLeaves.forEach(leaf => delete all[leaf])
                root.inputOptionsManager.setBlock("animations", all)
            }
            root.inputOptionsManager.resetOptions(tabEnd.keys)
        }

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
            onClicked: tabEnd.reset()
        }
    }

    SettingsTabIntro {
        settings: root.settings
        visible: !root.hasOptions
        text: "Window settings need DynoShell's Hyprland options service, which is not running in this window."
    }

    // The controls show the settings, not what a mode has turned off for now.
    SettingsBanner {
        readonly property var modes: root.hasOptions && root.inputOptionsManager.modeManager !== null ? root.inputOptionsManager.modeManager.active : []

        settings: root.settings
        visible: modes.length > 0 && root.currentTab !== "automatic"
        tone: "info"
        icon: "bolt"
        heading: modes.map(m => m.label).join(" and ") + (modes.length > 1 ? " are on" : " is on")
        detail: modes.map(m => m.why).join(" ") + " Some effects are off until it ends."
        secondaryLabel: "Show"
        onSecondaryClicked: root.currentTab = "automatic"
    }

    // =================================
    // STYLES
    // =================================

    SettingsTabPane {
        tab: "styles"

        Stage {
            effective: styleList.picture || root.effective
            animation: styleList.picture ? styleList.picture.windowAnimation : root.shell("windowAnimation", "hyprland")
            speed: styleList.picture ? styleList.picture.animationSpeed : root.shell("animationSpeed", 5)
            curve: WindowAnimations.curveOf(styleList.picture ? styleList.picture.animationCurve : root.shell("animationCurve", "dynoshell"), root.ownCurves) || WindowAnimations.curveOf("dynoshell", [])
        }

        WindowStyleList {
            id: styleList

            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
        }

        StatusLine {}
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

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Living border"
            icon: "repeat"
            description: "The colours of the border run around the window."
        }

        Turning {
            leafId: "borderangle"
            gradient: root.effective.borderActive || null
        }

        TabEnd {
            words: "Use my config for borders"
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

        Sections { tab: "shadow" }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Living shadow and glow"
            icon: "repeat"
            description: "Their colours run around the window."
        }

        Turning {
            leafId: "shadowangle"
            gradient: root.effective.shadowColours || null
        }

        Turning {
            leafId: "glowangle"
            gradient: root.effective.glowColours || null
        }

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
            leaves: ["shadowangle", "glowangle"]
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
    // WORKSPACES
    // =================================

    SettingsTabPane {
        tab: "workspaces"

        // The picture follows the place that is folded out.
        Stage {
            effective: places.openAt === "" ? root.effective : WindowPlaces.picture(places.openAt, WindowPlaces.setOf(places.places, places.openAt), root.effective)
            alone: WindowPlaces.kindOf(places.openAt) === "alone"
        }

        WindowPlaceList {
            id: places

            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
        }

        Sections { tab: "workspaces" }

        TabEnd {
            words: "Use my config for workspaces"
            keys: WindowOptions.keysOf("workspaces").concat(["places"])
        }
    }

    // =================================
    // WINDOW RULES
    // =================================

    SettingsTabPane {
        tab: "rules"

        SettingsTabIntro {
            settings: root.settings
            text: "A rule says what happens to the windows of one app: where they open, how they look, how they behave. Where it opens counts for windows opened later; most of the rest changes open windows at once."
        }

        Rules { kind: "window" }

        StatusLine {}
    }

    // =================================
    // PANELS
    // =================================

    SettingsTabPane {
        tab: "panels"

        SettingsTabIntro {
            settings: root.settings
            text: "Bars, launchers, notifications and menus are not windows. Hyprland calls them layers, and they have rules of their own."
        }

        Rules { kind: "layer" }

        StatusLine {}
    }

    // =================================
    // WINDOW ANIMATIONS
    // =================================

    SettingsTabPane {
        tab: "animations"

        Stage { id: animationStage }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Quick choice"
            icon: "bolt"
            description: "One click sets the style, the time and the curve for windows and workspaces."
        }

        Flow {
            visible: root.hasOptions
            width: parent.width
            spacing: 8

            Repeater {
                model: WindowAnimations.FEELS

                SettingsPill {
                    required property var modelData

                    settings: root.settings
                    label: modelData.label
                    selected: WindowAnimations.feelOf(root.values) === modelData.id
                    onClicked: {
                        root.inputOptionsManager.setOptions(modelData.values)
                        animationStage.play()
                    }
                }
            }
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
                    animationStage.play()
                }
            }

            SettingsDropdown {
                settings: root.settings
                title: "Workspace switch"
                icon: "layers"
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
                description: !root.animates ? root.animatesHint : root.chosenCurve !== null && root.chosenCurve.type === "spring" ? "A spring takes its own time." : "How long it takes. Higher is slower."
                enabled: root.animates && (root.chosenCurve === null || root.chosenCurve.type !== "spring")
                value: root.shell("animationSpeed", 5) / 10
                minimum: 0.1
                maximum: 2
                stepSize: 0.1
                decimals: 1
                unit: " s"
                onValueEdited: next => {
                    root.set("animationSpeed", Math.round(next * 10))
                    animationStage.play()
                }
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Choose a curve"
            icon: "wind"
            description: root.animates ? "How the movement starts and ends, for the two choices above. A curve past the upper line overshoots." : root.animatesHint
        }

        CurveTiles {
            visible: root.hasOptions
            enabled: root.animates
            settings: root.settings
            own: root.ownCurves
            value: root.shell("animationCurve", "dynoshell")
            onPicked: id => {
                root.set("animationCurve", id)
                animationStage.play()
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "Own curves"
            icon: "compose"
            description: root.ownCurves.length === 0 ? "Draw one, or build a spring. It then stands with the others above and in every list of curves." : ""
        }

        Column {
            visible: root.hasOptions && root.ownCurves.length > 0
            width: parent.width

            Repeater {
                // By number, so that a curve being dragged is not built anew.
                model: root.ownCurves.length

                SettingsExpander {
                    id: curveRow

                    required property int index
                    readonly property var curve: root.ownCurves[index] || WindowAnimations.newCurve([], "bezier")

                    settings: root.settings
                    title: curveRow.curve.name
                    icon: "wind"
                    description: curveRow.curve.type === "spring"
                        ? "Spring, takes " + (WindowAnimations.milliseconds(curveRow.curve, 0) / 1000).toFixed(1) + " s"
                        : "Curve " + curveRow.curve.points.join(", ")
                    ownerDecides: true
                    expanded: root.openCurve === index
                    onToggled: open => root.openCurve = open ? index : -1

                    headerExtra: CurveGraph {
                        width: 54
                        height: 30
                        curve: curveRow.curve
                        ink: root.settings.popupColors.common.accent
                    }

                    Loader {
                        id: curveBody

                        width: parent.width
                        active: curveRow.expanded || curveBody.item !== null
                        sourceComponent: CurveEditor {
                            width: curveBody.width
                            settings: root.settings
                            curve: curveRow.curve
                            trySpeed: Math.max(4, root.shell("animationSpeed", 5))
                            onEdited: next => root.setCurves(root.ownCurves.map((c, i) => i === curveRow.index ? next : c))
                            onRemoveRequested: {
                                root.openCurve = -1
                                root.setCurves(root.ownCurves.filter((c, i) => i !== curveRow.index))
                            }
                        }
                    }
                }
            }
        }

        Row {
            visible: root.hasOptions
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "New curve"
                icon: "compose"
                enabled: root.ownCurves.length < WindowAnimations.MAX_CURVES
                onClicked: root.addCurve("bezier")
            }

            SettingsButton {
                settings: root.settings
                label: "New spring"
                icon: "repeat"
                enabled: root.ownCurves.length < WindowAnimations.MAX_CURVES
                onClicked: root.addCurve("spring")
            }
        }

        SettingsSection {
            visible: root.hasOptions
            settings: root.settings
            heading: "One by one"
            icon: "animation"
            description: "Each animation of Hyprland on its own. What is set here counts more than the quick choice."
        }

        Column {
            visible: root.hasOptions
            width: parent.width

            Repeater {
                model: root.hasOptions ? WindowAnimations.GROUPS : []

                SettingsExpander {
                    id: groupRow

                    required property var modelData
                    readonly property var leaves: WindowAnimations.leavesOf(modelData.id)
                    readonly property int chosen: leaves.filter(l => root.values.animations !== undefined && root.values.animations[l.id] !== undefined).length

                    settings: root.settings
                    title: modelData.heading
                    icon: modelData.icon
                    description: leaves.length + " animations" + (chosen > 0 ? ", " + chosen + " set here" : "")

                    Loader {
                        id: groupBody

                        width: parent.width
                        active: groupRow.expanded || groupBody.item !== null
                        sourceComponent: NestedRows {
                            width: groupBody.width
                            settings: root.settings

                            Repeater {
                                model: groupRow.leaves

                                AnimationRow {
                                    required property var modelData

                                    settings: root.settings
                                    manager: root.inputOptionsManager
                                    leaf: modelData
                                }
                            }
                        }
                    }
                }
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
            keys: root.animationKeys
        }
    }

    // =================================
    // SHORTCUTS
    // =================================

    SettingsTabPane {
        tab: "shortcuts"

        Loader {
            width: parent.width
            active: root.keybindingsManager !== null

            sourceComponent: WindowShortcutList {
                settings: root.settings
                keybindingsManager: root.keybindingsManager
            }
        }

        SettingsHint {
            settings: root.settings
            visible: root.keybindingsManager === null
            text: "Shortcuts are not available in this window."
        }
    }

    // =================================
    // AUTOMATIC
    // =================================

    SettingsTabPane {
        tab: "automatic"

        WindowModeList {
            visible: root.hasOptions
            settings: root.settings
            manager: root.inputOptionsManager
        }

        StatusLine {}
    }
}
