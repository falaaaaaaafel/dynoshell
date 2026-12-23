import QtQuick
import "../data/WindowOptions.js" as WindowOptions
import "../data/WindowRules.js" as WindowRules

// One rule of Settings > Windows (R70): a row with what it finds, what it does
// and a switch. It folds out into the rows of WindowRules.js: which windows,
// then the effects in groups. The rows are built when a group is first opened.
SettingsExpander {
    id: root

    // "window" or "layer".
    required property string kind
    required property var rule
    // InputOptionsManager.
    required property var manager

    // Where it stands in the list, for the arrows.
    property int place: 0
    property int count: 1

    signal ruleEdited(var next)
    signal moveRequested(int by)
    signal copyRequested()
    signal removeRequested()

    readonly property int found: WindowRules.countOpen(root.kind, root.rule, root.kind === "layer" ? root.manager.openLayers : root.manager.openApps)

    function change(part, key, value) {
        root.ruleEdited(WindowRules.withPart(root.kind, root.rule, part, key, value))
    }

    icon: root.kind === "layer" ? "popups" : "windows"
    title: WindowRules.titleOf(root.rule)
    description: (root.rule.off ? "Off. " : "") + (Object.keys(root.rule.match).length === 0
        ? (root.kind === "layer" ? "Say which panel first." : "Say which windows first.")
        : WindowRules.summaryOf(root.kind, root.rule))

    headerExtra: SwitchButton {
        settings: root.settings
        words: root.title
        value: root.rule.off !== true
        onValueEdited: next => root.ruleEdited(WindowRules.cleanRule(root.kind, Object.assign({}, root.rule, { off: !next })))
    }

    component Rows: Column {
        id: rows

        required property var table
        // "match" or "set".
        required property string part

        readonly property var shown: WindowRules.shownPart(rows.part === "match" ? WindowRules.tables(root.kind).matches : WindowRules.tables(root.kind).effects, root.rule[rows.part])

        width: parent ? parent.width : 400

        Repeater {
            model: rows.table

            OptionRow {
                id: row

                required property var modelData

                readonly property string missing: rows.part === "set" ? WindowOptions.missing(modelData, root.manager.hyprInfo) : ""

                settings: root.settings
                option: modelData
                now: rows.shown[modelData.key]
                changed: Object.prototype.hasOwnProperty.call(root.rule[rows.part], modelData.key)
                usable: row.missing === "" && (rows.part === "match" || WindowRules.usable(root.kind, root.rule, modelData))
                note: row.missing !== "" ? row.missing : modelData.help || ""
                undoWords: "Not in this rule"
                info: root.manager.hyprInfo
                context: root.manager.colourContext
                onEdited: next => root.change(rows.part, modelData.key, next)
                onUndone: root.change(rows.part, modelData.key, undefined)
            }
        }
    }

    // Plain rows, then "Advanced" with the rest.
    component Group: SettingsExpander {
        id: group

        required property string part
        required property var plainRows
        required property var foldedRows
        // What it says when nothing in it is chosen.
        property string hint: ""

        readonly property int chosen: plainRows.concat(foldedRows).filter(o => Object.prototype.hasOwnProperty.call(root.rule[group.part], o.key)).length

        settings: root.settings
        description: (chosen > 0 ? chosen + " chosen. " : "") + hint

        Loader {
            id: body

            width: parent.width
            active: group.expanded || body.item !== null

            sourceComponent: NestedRows {
                width: body.width
                settings: root.settings
                spacing: 4

                Rows {
                    part: group.part
                    table: group.plainRows
                }

                SettingsExpander {
                    id: more

                    readonly property int chosen: group.foldedRows.filter(o => Object.prototype.hasOwnProperty.call(root.rule[group.part], o.key)).length

                    visible: group.foldedRows.length > 0
                    settings: root.settings
                    title: "Advanced"
                    icon: group.icon
                    description: group.foldedRows.length + (group.foldedRows.length === 1 ? " more setting" : " more settings") + (chosen > 0 ? ", " + chosen + " chosen" : "")
                    expanded: false

                    Loader {
                        id: moreBody

                        width: parent.width
                        active: more.expanded || moreBody.item !== null
                        sourceComponent: Rows {
                            width: moreBody.width
                            part: group.part
                            table: group.foldedRows
                        }
                    }
                }
            }
        }
    }

    Loader {
        id: editor

        width: parent.width
        active: root.expanded || editor.item !== null

        sourceComponent: NestedRows {
            width: editor.width
            settings: root.settings
            spacing: 4

            Group {
                title: root.kind === "layer" ? "Which panel" : "Which windows"
                icon: "search"
                part: "match"
                plainRows: WindowRules.matchesOf(root.kind, false)
                foldedRows: WindowRules.matchesOf(root.kind, true)
                hint: root.found < 0 ? "Every line that is filled in must fit."
                    : root.found === 0 ? "Finds nothing that is open now."
                    : "Finds " + root.found + (root.kind === "layer" ? (root.found === 1 ? " open panel now." : " open panels now.") : (root.found === 1 ? " open window now." : " open windows now."))
                expanded: Object.keys(root.rule.match).length === 0
            }

            Repeater {
                model: WindowRules.tables(root.kind).groups

                Group {
                    required property var modelData

                    title: modelData.heading
                    icon: modelData.icon
                    part: "set"
                    plainRows: WindowRules.effectsOf(root.kind, modelData.id, false)
                    foldedRows: WindowRules.effectsOf(root.kind, modelData.id, true)
                    hint: modelData.note || ""
                    expanded: root.kind === "layer"
                }
            }

            SettingsTextField {
                settings: root.settings
                title: "Name of this rule"
                icon: "text"
                description: "Only for you. Empty: the app's name."
                placeholder: root.title
                maximumLength: WindowRules.MAX_NAME
                value: root.rule.name || ""
                onValueEdited: next => root.ruleEdited(WindowRules.cleanRule(root.kind, Object.assign({}, root.rule, { name: next })))
            }

            Flow {
                width: parent.width
                spacing: 8

                SettingsButton { settings: root.settings; label: "Duplicate"; icon: "layers"; onClicked: root.copyRequested() }
                SettingsButton { settings: root.settings; label: "Move up"; icon: "arrow-up"; enabled: root.place > 0; onClicked: root.moveRequested(-1) }
                SettingsButton { settings: root.settings; label: "Move down"; icon: "arrow-down"; enabled: root.place < root.count - 1; onClicked: root.moveRequested(1) }
                SettingsButton { settings: root.settings; label: "Remove rule"; icon: "trash"; danger: true; onClicked: root.removeRequested() }
            }
        }
    }
}
