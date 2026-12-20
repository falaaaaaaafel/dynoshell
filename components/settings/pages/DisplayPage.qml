import QtQuick
import ".."
import "../../data/Displays.js" as Displays

// Settings > Display: a picture of the monitors (click to pick, drag to
// move), then the picked monitor's resolution, refresh rate, scale, rotation,
// variable refresh rate, 10-bit colour, mirroring and on/off (DisplayManager,
// which reads Hyprland only while this page is open), brightness
// (SystemLevelsManager, shared with the Control Centre) and the night light
// (NightLightManager with hyprsunset).
Column {
    id: root

    required property var settings
    property var preferences: null

    property var levelsService: null
    property var displayManager: null
    property var nightLight: null
    property string configDirectory: ""

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "displays", label: "Displays" }, { id: "light", label: "Brightness & night light" }]
    property string currentTab: "displays"

    readonly property bool hasDisplays: root.displayManager !== null
    readonly property var monitors: root.hasDisplays ? root.displayManager.monitors : []
    readonly property bool usable: root.hasDisplays && root.displayManager.available

    // The picked monitor: the focused one until another is picked.
    property string pickedName: ""
    readonly property var current: {
        const list = root.monitors
        return list.find(m => m.name === root.pickedName)
            || list.find(m => m.focused)
            || list[0]
            || null
    }
    readonly property string currentResolution: root.current ? root.current.width + "x" + root.current.height : ""
    readonly property bool currentOn: root.current !== null && !root.current.disabled

    readonly property bool nightOn: root.preferences !== null && root.preferences.nightLightEnabled

    readonly property bool brightnessUsable:
        root.levelsService !== null && root.levelsService.brightnessAvailable === true

    function monitorOptions(list) {
        return list.map(m => ({ value: m.name, label: Displays.label(m) + " (" + m.name + ")", icon: "display" }))
    }

    function details(m) {
        if (!m)
            return ""
        const parts = [m.name]
        const inches = Displays.diagonalInches(m)
        if (inches > 0)
            parts.push(inches + "″")
        if (Displays.isBuiltIn(m))
            parts.push("built-in")
        if (!m.disabled)
            parts.push(m.width + " × " + m.height + " at " + Displays.rateLabel(m.refresh) + ", " + Math.round(m.scale * 100) + " %")
        else
            parts.push("off")
        return parts.join(" · ")
    }

    Component.onCompleted: if (root.levelsService !== null) root.levelsService.refresh()

    // "Keep these settings?" after a change that could leave a screen unreadable.
    SettingsBanner {
        settings: root.settings
        visible: root.hasDisplays && root.displayManager.confirm !== null

        heading: "Keep these settings?"
        detail: root.hasDisplays
            ? "The previous settings come back in " + root.displayManager.secondsLeft + " s unless you keep these."
            : ""
        tone: "info"
        icon: "display"
        actionLabel: "Keep"
        secondaryLabel: "Revert"

        onActionClicked: root.displayManager.keep()
        onSecondaryClicked: root.displayManager.revert()
    }

    SettingsTabPane {
        tab: "displays"

        SettingsTabIntro {
            settings: root.settings
            text: root.monitors.length > 1 ? "Click a display to set it up; drag it to place it next to another." : ""
        }

        DisplayArrangement {
            settings: root.settings
            visible: root.usable

            title: "Arrangement"

            monitors: root.monitors
            selected: root.current ? root.current.name : ""

            onPicked: name => root.pickedName = name
            onMoved: (name, x, y) => root.displayManager.setPosition(name, x, y)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.monitors.length > 1

            title: "Display to set up"
            icon: "display"
            description: root.details(root.current)

            options: root.monitorOptions(root.monitors)
            value: root.current ? root.current.name : ""

            onValueEdited: next => root.pickedName = next
        }

        SettingsInfoRow {
            settings: root.settings
            visible: root.usable && root.monitors.length === 1

            label: root.current ? Displays.label(root.current) : ""
            value: root.details(root.current)
            icon: "display"
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable && root.monitors.length > 1

            title: "Use this display"
            icon: "display"
            description: "Off leaves the display dark; windows move to the others."

            value: root.currentOn
            enabled: !root.currentOn || Displays.canDisable(root.monitors, root.current ? root.current.name : "")

            onValueEdited: on => root.displayManager.setEnabled(root.current.name, on)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn && root.current.modes.length > 0

            title: "Resolution"
            icon: "size"

            options: Displays.resolutions(root.current)
            value: root.currentResolution

            onValueEdited: next => root.displayManager.setMode(root.current.name, next, Displays.closestRate(root.current, next, root.current.refresh))
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn && root.current.modes.length > 0

            title: "Refresh rate"
            icon: "speed"
            description: "Higher is smoother; it uses a little more power."

            options: Displays.refreshRates(root.current, root.currentResolution)
            value: root.current ? Displays.closestRate(root.current, root.currentResolution, root.current.refresh) : ""

            onValueEdited: next => root.displayManager.setMode(root.current.name, root.currentResolution, next)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn

            title: "Scale"
            icon: "text"
            description: "Makes text and windows bigger on a sharp screen."

            options: Displays.scaleOptions(root.current)
            value: root.current ? String(Math.round(root.current.scale * 10000) / 10000) : ""

            onValueEdited: next => root.displayManager.setScale(root.current.name, next)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn

            title: "Rotation"
            icon: "repeat"

            options: Displays.ROTATIONS
            value: root.current ? String(root.current.transform) : "0"

            onValueEdited: next => root.displayManager.setRotation(root.current.name, next)
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable && root.currentOn && (root.current.vrrCapable || root.current.vrr)

            title: "Variable refresh rate"
            icon: "speed"
            description: "Adaptive sync (FreeSync / G-Sync compatible): smoother games and video, no tearing."

            value: root.current ? root.current.vrr : false

            onValueEdited: on => root.displayManager.setVrr(root.current.name, on)
        }

        SettingsToggle {
            settings: root.settings
            visible: root.usable && root.currentOn

            title: "10-bit colour"
            icon: "palette"
            description: "Smoother gradients on displays that support it. Some screen recorders do not."

            value: root.current ? root.current.tenBit : false

            onValueEdited: on => root.displayManager.setTenBit(root.current.name, on)
        }

        SettingsDropdown {
            settings: root.settings
            visible: root.usable && root.currentOn && root.monitors.length > 1

            title: "Mirror"
            icon: "layers"
            description: "Show the same picture as another display."

            options: [{ value: "", label: "Do not mirror" }].concat(
                root.monitorOptions(root.monitors.filter(m => root.current && m.name !== root.current.name && !m.disabled)))
            value: root.current ? root.current.mirrorOf : ""

            onValueEdited: next => root.displayManager.setMirror(root.current.name, next)
        }

        Row {
            visible: root.usable && root.current !== null && root.displayManager.rules[root.current.name] !== undefined
            spacing: 8

            SettingsButton {
                settings: root.settings
                label: "Reset this display"
                icon: "reset"
                enabled: root.hasDisplays && !root.displayManager.busy

                onClicked: root.displayManager.resetDisplay(root.current.name)
            }
        }

        Text {
            visible: root.hasDisplays && root.displayManager.status !== ""
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: root.hasDisplays ? root.displayManager.status : ""
            color: root.hasDisplays && root.displayManager.statusIsError ? root.settings.popupColors.common.error : root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }

        Text {
            visible: !root.usable
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: !root.hasDisplays ? "Display settings are not available in this window."
                : root.displayManager.loaded ? "Display settings are not available. " + root.displayManager.problem
                : "Reading the displays…"
            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }

        // =================================
        // BRIGHTNESS
        // =================================
    }

    SettingsTabPane {
        tab: "light"

        SettingsSection {
            settings: root.settings
            heading: "Screen brightness"
            icon: "brightness"
        }

        SettingsSlider {
            settings: root.settings
            visible: root.brightnessUsable

            title: "Brightness"
            icon: "brightness"
            description: "One level for the built-in screen and every external monitor that supports DDC/CI."

            value: root.brightnessUsable ? root.levelsService.brightness : 0

            // The service never goes below 5 %, so the screen cannot be turned fully dark.
            minimum: 5
            maximum: 100
            stepSize: 1
            unit: " %"

            onValueEdited: value => root.levelsService.setBrightness(Math.round(value))
        }

        Text {
            visible: root.brightnessUsable
                && root.levelsService.externalDisplays !== undefined
                && root.levelsService.externalDisplays.length > 0

            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: {
                if (!visible)
                    return ""

                const names = root.levelsService.externalDisplays.map(d => d.name || "External monitor")
                return "External monitors: " + names.join(", ") + "."
            }

            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 10
        }

        Text {
            visible: !root.brightnessUsable

            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: root.levelsService !== null
                ? "Brightness control is not available. It needs brightnessctl for a laptop screen, or ddcutil for an external monitor."
                : "Brightness control is not available in this window."

            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }

        // =================================
        // NIGHT LIGHT
        // =================================

        SettingsSection {
            settings: root.settings
            visible: root.preferences !== null
            heading: "Night light"
            description: "A warmer screen in the evening is easier on the eyes. Uses hyprsunset."
            icon: "moon"
        }

        SettingsToggle {
            settings: root.settings
            visible: root.preferences !== null

            title: "Turn on night light"
            icon: "moon"

            value: root.preferences ? root.preferences.nightLightEnabled : false

            onValueEdited: on => root.preferences.nightLightEnabled = on
        }

        SettingsChoice {
            settings: root.settings
            visible: root.preferences !== null
            enabled: root.nightOn

            title: "Night light schedule"
            icon: "clock"

            options: [{ value: "always", label: "Always on" }, { value: "schedule", label: "From – to" }]
            value: root.preferences ? root.preferences.nightLightMode : "always"

            onValueEdited: next => root.preferences.nightLightMode = next
        }

        SettingsTextField {
            settings: root.settings
            visible: root.preferences !== null
            enabled: root.nightOn && root.preferences.nightLightMode === "schedule"

            title: "Night light turns on at"
            icon: "moon"
            description: "24-hour time, e.g. 20:00."
            placeholder: "20:00"
            maximumLength: 5

            value: root.preferences ? root.preferences.nightLightFrom : ""
            problem: Displays.minutes(value) < 0 && value !== "" ? "Use HH:MM, e.g. 20:00." : ""

            onValueEdited: next => { if (Displays.minutes(next) >= 0) root.preferences.nightLightFrom = next }
        }

        SettingsTextField {
            settings: root.settings
            visible: root.preferences !== null
            enabled: root.nightOn && root.preferences.nightLightMode === "schedule"

            title: "Night light turns off at"
            icon: "sun"
            description: "If this is earlier than the start, the night light stays on past midnight."
            placeholder: "07:00"
            maximumLength: 5

            value: root.preferences ? root.preferences.nightLightTo : ""
            problem: Displays.minutes(value) < 0 && value !== "" ? "Use HH:MM, e.g. 07:00." : ""

            onValueEdited: next => { if (Displays.minutes(next) >= 0) root.preferences.nightLightTo = next }
        }

        SettingsSlider {
            settings: root.settings
            visible: root.preferences !== null
            enabled: root.nightOn

            title: "Warmth"
            icon: "thermometer"
            description: "Lower is warmer (more orange). 6500 K is no change."

            value: root.preferences ? root.preferences.nightLightTemperature : 4000
            minimum: 1500
            maximum: 6500
            stepSize: 100
            unit: " K"

            onValueEdited: value => root.preferences.nightLightTemperature = Math.round(value / 100) * 100
        }

        Text {
            visible: root.nightLight !== null && root.nightLight.problem !== ""
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: root.nightLight ? root.nightLight.problem : ""
            color: root.settings.popupColors.common.error
            font.family: root.settings.fontFamily
            font.pixelSize: 11
        }

        Text {
            width: parent.width
            textFormat: Text.PlainText
            wrapMode: Text.WordWrap
            text: "Display changes are applied to the running Hyprland at once (Hyprland 0.55+ with a Lua config) and again after a reload while DynoShell runs. To keep them without DynoShell running, add  pcall(dofile, \"" + root.configDirectory + "/monitors.lua\")  to hyprland.lua, after your own monitor lines (pcall keeps a missing file from breaking the config)."
            color: root.settings.popupColors.common.secondaryText
            font.family: root.settings.fontFamily
            font.pixelSize: 10
        }
    }
}
