import QtQuick
import "../data/WindowOptions.js" as WindowOptions

// One row of WindowOptions.js (R70): the control that fits its type, showing
// the value Hyprland has now, and a button that gives the option back to the
// person's own config once it was changed here. Dimmed while the option does
// nothing, and while the running Hyprland does not have it (then it says so).
Item {
    id: root

    required property var settings
    required property var option
    // InputOptionsManager.
    required property var manager

    readonly property var info: root.manager.hyprInfo
    readonly property var now: root.manager.effective[root.option.key]
    readonly property bool changed: Object.prototype.hasOwnProperty.call(root.manager.values, root.option.key)
    readonly property string missing: WindowOptions.missing(root.option, root.info)
    readonly property bool usable: root.missing === "" && WindowOptions.inUse(root.option, root.manager.effective)
    readonly property string note: root.missing !== "" ? root.missing : WindowOptions.noteOf(root.option, root.now)

    // The control itself, for tests.
    readonly property alias control: loader.item

    function set(next) {
        root.manager.setOption(root.option.key, next)
    }

    width: parent ? parent.width : 400
    implicitHeight: loader.height
    height: implicitHeight

    Loader {
        id: loader

        width: root.width - 36
        enabled: root.usable

        sourceComponent: root.option.type === "bool" ? toggle
            : root.option.type === "text" ? field
            : root.option.type === "colour" ? colour
            : root.option.type === "colours" ? gradient
            : root.option.choices ? choice
            : slider
    }

    // The same place on every row, so the switches and sliders line up.
    SettingsIconButton {
        visible: root.changed
        x: root.width - width
        y: Math.min(9, (root.height - height) / 2)
        settings: root.settings
        icon: "reset"
        label: "Use my config"
        onClicked: root.manager.resetOption(root.option.key)
    }

    Component {
        id: toggle

        SettingsToggle {
            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            value: root.now === true
            onValueEdited: next => root.set(next)
        }
    }

    Component {
        id: slider

        SettingsSlider {
            // 0..1 values are shown as 0..100 %.
            readonly property real times: root.option.percent ? 100 : 1

            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            value: Number(root.now) * times
            minimum: WindowOptions.sliderMin(root.option, root.info, root.now) * times
            maximum: WindowOptions.sliderMax(root.option, root.info, root.now) * times
            stepSize: (root.option.step || 1) * times
            decimals: root.option.percent || !root.option.step ? 0 : root.option.decimals || (root.option.step < 0.1 ? 2 : 1)
            unit: root.option.percent ? " %" : root.option.unit || ""
            onValueEdited: next => root.set(next / times)
        }
    }

    Component {
        id: choice

        SettingsChoice {
            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            options: WindowOptions.choicesOf(root.option, root.info, root.now)
            value: String(root.now)
            onValueEdited: next => root.set(root.option.type === "int" ? Number(next) : next)
        }
    }

    Component {
        id: field

        SettingsTextField {
            id: textField

            settings: root.settings
            title: root.option.title
            icon: root.option.icon
            description: root.note
            placeholder: root.option.placeholder || ""
            maximumLength: root.option.maxLength
            value: String(root.now)
            onValueEdited: next => {
                const fits = WindowOptions.clean(root.option, next) !== undefined

                textField.problem = fits ? "" : root.option.problem
                if (fits)
                    root.set(next)
            }
        }
    }

    Component {
        id: colour

        SettingsColour {
            settings: root.settings
            title: root.option.title
            value: root.now || "white"
            context: root.manager.colourContext
            seeThrough: true
            onValueEdited: next => root.set(next)
        }
    }

    Component {
        id: gradient

        SettingsGradient {
            settings: root.settings
            title: root.option.title
            hint: root.note
            value: root.now
            context: root.manager.colourContext
            single: !WindowOptions.takesGradient(root.option, root.info)
            tintable: root.option.tint === true
            likeShell: root.option.shell === true
            onValueEdited: next => root.set(next)
        }
    }
}
