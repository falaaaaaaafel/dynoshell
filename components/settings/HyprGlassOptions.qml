import QtQuick
import "../data/HyprGlass.js" as HyprGlass
import "../data/LiquidGlass.js" as LiquidGlass
import "../data/WindowOptions.js" as WindowOptions

// The glass of the HyprGlass plugin (Settings > Liquid Glass, R79): its presets,
// the person's own glass beside them, and every option it has. Rows that do
// nothing with the values there are now are left out.
Column {
    id: root

    required property var settings

    // The preference (LiquidGlass.parse).
    required property string stored
    // The rows about how see-through windows are belong to Hyprland: what
    // WindowOptionRow asks of InputOptionsManager.
    required property var look

    signal edited(string text)

    readonly property var state: LiquidGlass.parse(root.stored)
    // Colours and brightness are kept for each theme.
    readonly property bool dark: root.settings.isDarkAppearance
    readonly property var values: HyprGlass.valuesOf(root.state.pane, root.dark)
    readonly property var changes: HyprGlass.changes(root.state.pane, root.dark)
    readonly property string current: LiquidGlass.currentPreset(root.state)
    // The person's own: the one that is on, or the one from before.
    readonly property var own: root.current === "own" ? root.state.pane : root.state.own

    // SettingsBoxedLists draws its cards around the rows inside.
    readonly property bool holdsSettingsRows: true

    width: parent ? parent.width : 400
    spacing: 14

    component Tile: PictureTile {
        id: tile

        required property string preset
        required property var pane

        readonly property var look: HyprGlass.picture(HyprGlass.valuesOf(tile.pane, root.dark))

        width: Math.floor((presets.width - presets.spacing * (presets.perRow - 1)) / presets.perRow)
        settings: root.settings
        selected: root.current === tile.preset

        onPicked: root.edited(LiquidGlass.withFlag(LiquidGlass.withPreset(root.stored, tile.preset), "on", true))

        GlassPicture {
            anchors.fill: parent
            settings: root.settings
            look: tile.look.look
            haze: tile.look.haze
        }
    }

    component Row: OptionRow {
        id: row

        settings: root.settings
        now: root.values[row.option.key]
        changed: Object.prototype.hasOwnProperty.call(root.changes, row.option.key)
        usable: HyprGlass.inUse(row.option, root.values)
        note: WindowOptions.noteOf(row.option, row.now)
        undoWords: "Back to the preset"
        context: root.look.colourContext
        visible: usable

        onEdited: next => root.edited(LiquidGlass.withPaneValue(root.stored, row.option.key, next, root.dark))
        onUndone: root.edited(LiquidGlass.withoutPane(root.stored, [row.option.key]))
    }

    component Clearness: WindowOptionRow {
        required property string modelData

        settings: root.settings
        manager: root.look
        option: WindowOptions.option(modelData)
        undoWords: "Back to the default"
    }

    SettingsSection {
        settings: root.settings
        heading: "Kinds of glass"
        icon: "appearance"
        description: "One click sets the glass. How see-through windows are, gaps, borders and shadows stay."
    }

    Flow {
        id: presets

        // As many equal tiles as fit, so the right edge lines up.
        readonly property int perRow: Math.max(2, Math.floor((presets.width + presets.spacing) / 166))

        // Pictures between the cards, not a row in one.
        readonly property bool boxedByItself: true

        width: parent.width
        spacing: 8

        Repeater {
            model: HyprGlass.PRESETS

            Tile {
                required property var modelData

                preset: modelData.id
                pane: HyprGlass.clean({ preset: modelData.id })
                name: modelData.label
                words: modelData.help
            }
        }

        Tile {
            visible: root.own !== null
            preset: "own"
            pane: root.own !== null ? root.own : root.state.pane
            name: "Yours"
            words: HyprGlass.preset(pane.preset).label + " with your changes."
        }
    }

    SettingsSection {
        settings: root.settings
        heading: "The glass"
        icon: "opacity"
    }

    Column {
        width: parent.width

        Repeater {
            model: ["activeOpacity", "inactiveOpacity"]

            Clearness {}
        }

        Repeater {
            model: HyprGlass.rowsOf("main")

            Row {
                required property var modelData
                option: modelData
            }
        }
    }

    // One card for each group.
    Column {
        width: parent.width

        Repeater {
            model: HyprGlass.GROUPS

            SettingsExpander {
                id: group

                required property var modelData

                readonly property var rows: HyprGlass.rowsOf(group.modelData.id)
                readonly property int more: group.modelData.id === "behind" ? 1 : 0
                readonly property int count: group.rows.filter(o => HyprGlass.inUse(o, root.values)).length + group.more
                readonly property int changedHere: group.rows.filter(o => Object.prototype.hasOwnProperty.call(root.changes, o.key)).length

                settings: root.settings
                title: group.modelData.heading
                icon: group.modelData.icon
                description: group.count + (group.count === 1 ? " setting" : " settings") + (group.changedHere > 0 ? ", " + group.changedHere + " changed" : "")

                Repeater {
                    model: group.rows

                    Row {
                        required property var modelData
                        option: modelData
                    }
                }

                Repeater {
                    model: group.more > 0 ? ["fullscreenOpacity"] : []

                    Clearness {}
                }
            }
        }
    }
}
