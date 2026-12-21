import QtQuick
import "../../layout"
import ".."
import "../../theme/PaletteCatalog.js" as PaletteCatalog
import "../../theme/AccentGenerator.js" as AccentGenerator
import "../../data/OsLogoCatalog.js" as OsLogoCatalog

Column {
    id: root

    required property var settings
    required property var preferences

    width: parent ? parent.width : 400
    spacing: 18

    // Tabs (SettingsTabPane below).
    readonly property var tabs: [{ id: "colours", label: "Colours" }, { id: "surfaces", label: "Surfaces & media" }, { id: "identity", label: "Island identity" }]
    property string currentTab: "colours"

    // The theme under the pointer (its name is shown while hovering).
    property string hoveredTheme: ""

    readonly property string chosenTheme: root.preferences.accentThemeId

    SettingsChoice {
        settings: root.settings

        title: "Appearance mode"
        description: "Dark or light surfaces for the Island, popups and this window."
        icon: "palette"

        options: [
            { value: "dark", label: "Dark", icon: "moon" },
            { value: "light", label: "Light", icon: "sun" }
        ]
        value: root.preferences.appearanceMode

        onValueEdited: next => root.preferences.appearanceMode = next
    }

    SettingsTabPane {
        tab: "colours"

        SettingsTabIntro {
            settings: root.settings
            text: "The accent is the colour of switches, sliders, highlights and the Island's accents. Every theme is checked for readable text in dark and light mode."
        }

        // Caption with the name of the chosen (or hovered) theme. The text
        // "Accent theme" is what Settings search scrolls to.
        Row {
            spacing: 8

            Text {
                textFormat: Text.PlainText
                font.family: root.settings.fontFamily
                text: "Accent theme"
                color: root.settings.popupColors.common.text
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Text {
                objectName: "accentThemeName"

                textFormat: Text.PlainText
                font.family: root.settings.fontFamily

                text:
                    PaletteCatalog.themeLabel(root.hoveredTheme !== "" ? root.hoveredTheme : root.chosenTheme)

                color: root.settings.popupColors.common.secondaryText
                font.pixelSize: 12
            }
        }

        // One round swatch per theme, grouped by colour family.
        component ThemeSwatch: Item {
            id: swatch

            required property string themeId
            property string label: PaletteCatalog.themeLabel(themeId)

            readonly property bool chosen: root.chosenTheme === swatch.themeId

            // The theme's own accent with the current options and mode.
            readonly property color swatchColor:
                PaletteCatalog.getPalette(
                    PaletteCatalog.themeKey(swatch.themeId, { accent: root.preferences.customAccentColor }),
                    root.preferences.appearanceMode
                ).primary

            width: 34
            height: 34

            Accessible.role: Accessible.RadioButton
            Accessible.name: swatch.label
            Accessible.checked: swatch.chosen

            Rectangle {
                anchors.fill: parent

                radius: width / 2
                color: "transparent"

                border.width: swatch.chosen ? 2 : swatchArea.containsMouse ? 1 : 0
                border.color: root.settings.popupColors.common.accent
            }

            Rectangle {
                anchors.centerIn: parent

                width: swatch.chosen ? 24 : swatchArea.containsMouse ? 28 : 26
                height: width
                radius: width / 2

                color: swatch.swatchColor

                Behavior on width {
                    enabled: root.settings.motion.global.motionEnabled
                    NumberAnimation { duration: 120 }
                }

                AdaptiveIcon {
                    anchors.centerIn: parent

                    width: 12
                    height: 12
                    visible: swatch.chosen

                    settings: root.settings
                    source: root.settings.settingsIconSource("check")
                    tintColor: Qt.color(swatch.swatchColor).hslLightness > 0.55 ? "#101114" : "#FFFFFF"
                }
            }

            MouseArea {
                id: swatchArea

                anchors.fill: parent

                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                onContainsMouseChanged: {
                    if (swatchArea.containsMouse)
                        root.hoveredTheme = swatch.themeId
                    else if (root.hoveredTheme === swatch.themeId)
                        root.hoveredTheme = ""
                }

                onClicked: root.preferences.accentThemeId = swatch.themeId
            }
        }

        Column {
            objectName: "themeFamilies"

            width: parent.width
            spacing: 10

            Repeater {
                model: PaletteCatalog.getFamilies()

                delegate: Column {
                    id: familyBlock

                    required property var modelData

                    width: parent.width
                    spacing: 4

                    Text {
                        textFormat: Text.PlainText
                        font.family: root.settings.fontFamily
                        text: familyBlock.modelData.label
                        color: root.settings.popupColors.common.secondaryText
                        font.pixelSize: 10
                    }

                    Flow {
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: PaletteCatalog.themesIn(familyBlock.modelData.id)

                            delegate: ThemeSwatch {
                                required property var modelData

                                themeId: modelData.id
                                label: modelData.label
                            }
                        }
                    }
                }
            }

            // The person's own colour (set below).
            Column {
                width: parent.width
                spacing: 4

                Text {
                    textFormat: Text.PlainText
                    font.family: root.settings.fontFamily
                    text: "Your colour"
                    color: root.settings.popupColors.common.secondaryText
                    font.pixelSize: 10
                }

                ThemeSwatch {
                    objectName: "customSwatch"
                    themeId: PaletteCatalog.CUSTOM_ID
                }
            }
        }

        Flow {
            width: parent.width
            spacing: 8

            // Any other theme, chosen at random.
            SettingsButton {
                objectName: "surpriseButton"

                settings: root.settings
                label: "Surprise me"
                icon: "repeat"

                onClicked: {
                    const list = PaletteCatalog.getThemeList().filter(t => t.id !== root.chosenTheme)

                    root.preferences.accentThemeId = list[Math.floor(Math.random() * list.length)].id
                }
            }
        }

        SettingsTextField {
            id: customField

            settings: root.settings

            title: "Custom colour"
            icon: "palette"
            description: "Any colour as #RRGGBB, for example #FF6F61. DynoShell builds a readable theme from its hue, so very dark or very light colours work too."
            placeholder: PaletteCatalog.DEFAULT_CUSTOM_ACCENT
            maximumLength: 7
            value: root.preferences.customAccentColor

            problem: ""

            onValueEdited: nextValue => {
                const text = String(nextValue).trim()
                const hex = text.indexOf("#") === 0 ? text : "#" + text

                if (!/^#[0-9A-Fa-f]{6}$/.test(hex)) {
                    customField.problem = "Use six hexadecimal digits, for example #FF6F61."
                    return
                }

                customField.problem = ""
                root.preferences.customAccentColor = hex.toUpperCase()
                root.preferences.accentThemeId = PaletteCatalog.CUSTOM_ID
            }
        }

        // Hue of the custom colour, for people who do not think in hex.
        SettingsSlider {
            id: hueSlider

            settings: root.settings

            title: "Custom colour hue"
            icon: "palette"
            description: "Turns the custom colour around the colour wheel and uses it."
            minimum: 0
            maximum: 359
            unit: "°"
            value: Math.round(AccentGenerator.hexToOklch(root.preferences.customAccentColor) !== null
                ? AccentGenerator.hexToOklch(root.preferences.customAccentColor).h
                : 0)

            onValueEdited: nextValue => {
                root.preferences.customAccentColor = AccentGenerator.oklchToHex(0.66, 0.16, nextValue)
                root.preferences.accentThemeId = PaletteCatalog.CUSTOM_ID
            }
        }
    }

    SettingsTabPane {
        tab: "surfaces"

        SettingsSection {
            settings: root.settings
            heading: "Surfaces"
            description: "How the backgrounds of the Island, popups and this window look."
            icon: "layers"
        }

        SettingsChoice {
            settings: root.settings

            title: "Surface tint"
            icon: "opacity"
            description: "Mixes a little of the accent into the backgrounds and outlines."

            options: [
                { value: "none", label: "None" },
                { value: "subtle", label: "Subtle" },
                { value: "strong", label: "Strong" }
            ]
            value: root.preferences.surfaceTint

            onValueEdited: next => root.preferences.surfaceTint = next
        }

        SettingsChoice {
            settings: root.settings

            title: "Text contrast"
            icon: "eye"
            description: "High makes text, secondary text and outlines stronger."

            options: [
                { value: "standard", label: "Standard" },
                { value: "high", label: "High" }
            ]
            value: root.preferences.contrastLevel

            onValueEdited: next => root.preferences.contrastLevel = next
        }

        SettingsChoice {
            settings: root.settings

            title: "Dark surfaces"
            icon: "moon"
            description: "Black suits OLED screens and matches the hardware notch look; graphite is a softer dark grey. Light mode is not affected."

            options: [
                { value: "black", label: "Black" },
                { value: "graphite", label: "Graphite" }
            ]
            value: root.preferences.darkSurfaceStyle

            onValueEdited: next => root.preferences.darkSurfaceStyle = next
        }

        SettingsToggle {
            settings: root.settings

            title: "Outline around surfaces"
            icon: "shadow"
            description: "A thin line around the Island and its pills. It keeps them apart from a dark wallpaper or a black screen edge."

            value: root.preferences.surfaceOutlineEnabled

            onValueEdited: value =>
                root.preferences.surfaceOutlineEnabled = value
        }

        SettingsSlider {
            settings: root.settings

            enabled: root.preferences.surfaceOutlineEnabled

            title: "Outline width"
            icon: "size"
            value: root.preferences.surfaceOutlineWidth
            minimum: 0.5
            maximum: 2
            stepSize: 0.5
            decimals: 1
            unit: " px"

            onValueEdited: value =>
                root.preferences.surfaceOutlineWidth = value
        }

        SettingsSection {
            settings: root.settings
            heading: "Media colours"
            icon: "media"
        }

        SettingsToggle {
            settings: root.settings

            title: "Colours from the artwork"
            icon: "artwork"
            description: "While a track is playing, the system accent follows the colour of its cover. It returns to your accent theme when nothing plays."

            value: root.preferences.mediaAccentEnabled

            onValueEdited: value =>
                root.preferences.mediaAccentEnabled = value
        }
    }

    SettingsTabPane {
        tab: "identity"

        // A long list of systems: a dropdown with each logo instead of a grid of
        // every logo on the page.
        SettingsDropdown {
            settings: root.settings

            title: "Operating System Logo"
            description: "The logo shown on the DynoShell island."
            icon: "logo"

            maxListHeight: 340

            options: OsLogoCatalog.entries.map(entry => ({
                value: entry.id,
                label: entry.label,
                icon: root.settings.osLogoSourceFor(entry.id),
                tint: true
            }))
            value: OsLogoCatalog.canonicalId(root.preferences.osLogoId)

            onValueEdited: next => root.preferences.osLogoId = next
        }

        SettingsSection {
            settings: root.settings
            heading: "Text"
            icon: "text"
        }

        // Every installed family once, without hidden (dot) names; the list
        // is read when the page is built, not kept up to date.
        SettingsDropdown {
            id: fontDropdown

            settings: root.settings

            title: "Interface font"
            description: "The font of the Island, its popups and this window. Type a few letters to jump in the list."
            icon: "text"

            maxListHeight: 340

            readonly property var families: {
                const seen = {}
                return Qt.fontFamilies().filter(name => {
                    if (name === "" || name[0] === "." || seen[name])
                        return false
                    seen[name] = true
                    return true
                })
            }

            options: [{ value: "", label: "System default" }]
                .concat(fontDropdown.families.map(name => ({ value: name, label: name })))
            value: root.preferences.interfaceFont

            onValueEdited: next => root.preferences.interfaceFont = next
        }

        // A sample in the chosen font, as the Island would show it.
        Rectangle {
            readonly property bool boxedByItself: true

            width: parent ? parent.width : 400
            height: sample.implicitHeight + 28
            radius: 16
            color: root.settings.popupColors.common.surfaceContainer
            border.width: 1
            border.color: root.settings.popupColors.common.outlineVariant

            Column {
                id: sample

                x: 18
                y: 14
                width: parent.width - 36
                spacing: 4

                Text {
                    textFormat: Text.PlainText
                    text: "12.59  Sun 21 Dec"
                    color: root.settings.popupColors.common.text
                    font.family: root.settings.fontFamily
                    font.pixelSize: 22
                    font.weight: Font.DemiBold
                    font.features: { "tnum": 1 }
                }

                Text {
                    width: parent.width
                    textFormat: Text.PlainText
                    text: "The quick brown fox jumps over the lazy dog. 0123456789"
                    elide: Text.ElideRight
                    color: root.settings.popupColors.common.secondaryText
                    font.family: root.settings.fontFamily
                    font.pixelSize: 13
                }
            }
        }
    }
}
