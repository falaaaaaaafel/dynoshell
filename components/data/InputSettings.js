.pragma library

// Keyboard, mouse and touchpad options that DynoShell can set in Hyprland.
// Pure data and functions, unit-tested.
//
// Only the options a person changed are stored (as JSON text in the
// `inputOptionsJson` preference) and written to Hyprland. An option that was
// never touched stays whatever the person's own hyprland.lua says.
//
// Option names and ranges were read from Hyprland's source
// (src/config/values/ConfigValues.cpp); in a Lua config `input:touchpad:tap-to-click`
// is written `input = { touchpad = { tap_to_click = ... } }`.

// type: bool | int | real | choice. `path` is the Lua table path.
var OPTIONS = [
    // Keyboard
    { key: "repeatRate", path: ["input", "repeat_rate"], hypr: "input:repeat_rate", type: "int", min: 1, max: 100, def: 25 },
    { key: "repeatDelay", path: ["input", "repeat_delay"], hypr: "input:repeat_delay", type: "int", min: 100, max: 1000, def: 600 },
    { key: "numlock", path: ["input", "numlock_by_default"], hypr: "input:numlock_by_default", type: "bool", def: false },

    // Mouse
    { key: "mouseSpeed", path: ["input", "sensitivity"], hypr: "input:sensitivity", type: "real", min: -1, max: 1, def: 0 },
    { key: "mouseAcceleration", path: ["input", "accel_profile"], hypr: "input:accel_profile", type: "choice", oneOf: ["adaptive", "flat"], def: "adaptive" },
    { key: "mouseNaturalScroll", path: ["input", "natural_scroll"], hypr: "input:natural_scroll", type: "bool", def: false },
    { key: "mouseLeftHanded", path: ["input", "left_handed"], hypr: "input:left_handed", type: "bool", def: false },
    { key: "mouseScrollSpeed", path: ["input", "scroll_factor"], hypr: "input:scroll_factor", type: "real", min: 0.1, max: 5, def: 1 },
    { key: "focusFollowsMouse", path: ["input", "follow_mouse"], hypr: "input:follow_mouse", type: "int", min: 0, max: 3, def: 1 },

    // Touchpad
    { key: "touchpadTapToClick", path: ["input", "touchpad", "tap_to_click"], hypr: "input:touchpad:tap-to-click", type: "bool", def: true },
    { key: "touchpadTapAndDrag", path: ["input", "touchpad", "tap_and_drag"], hypr: "input:touchpad:tap-and-drag", type: "bool", def: true },
    { key: "touchpadNaturalScroll", path: ["input", "touchpad", "natural_scroll"], hypr: "input:touchpad:natural_scroll", type: "bool", def: false },
    { key: "touchpadDisableWhileTyping", path: ["input", "touchpad", "disable_while_typing"], hypr: "input:touchpad:disable_while_typing", type: "bool", def: true },
    { key: "touchpadScrollSpeed", path: ["input", "touchpad", "scroll_factor"], hypr: "input:touchpad:scroll_factor", type: "real", min: 0.1, max: 5, def: 1 },
    { key: "touchpadMiddleEmulation", path: ["input", "touchpad", "middle_button_emulation"], hypr: "input:touchpad:middle_button_emulation", type: "bool", def: false },
    { key: "touchpadClickFingers", path: ["input", "touchpad", "clickfinger_behavior"], hypr: "input:touchpad:clickfinger_behavior", type: "bool", def: false }
]

// Choices that become XKB options (Hyprland's `kb_options`). Each group owns
// every option that starts with its prefix; "" means "nothing" (the normal key).
var KB_GROUPS = [
    { key: "capsLock", prefix: "caps:", choices: { normal: "", escape: "caps:escape", ctrl: "caps:ctrl_modifier", off: "caps:none" }, def: "normal" },
    { key: "composeKey", prefix: "compose:", choices: { off: "", ralt: "compose:ralt", menu: "compose:menu", rctrl: "compose:rctrl" }, def: "off" },
    { key: "layoutSwitch", prefix: "grp:", choices: { off: "", altshift: "grp:alt_shift_toggle", ctrlshift: "grp:ctrl_shift_toggle", winspace: "grp:win_space_toggle", caps: "grp:caps_toggle" }, def: "off" }
]

var MAX_JSON = 4096

function optionFor(key) {
    for (var i = 0; i < OPTIONS.length; i++)
        if (OPTIONS[i].key === key)
            return OPTIONS[i]

    return null
}

function groupFor(key) {
    for (var i = 0; i < KB_GROUPS.length; i++)
        if (KB_GROUPS[i].key === key)
            return KB_GROUPS[i]

    return null
}

function keys() {
    return OPTIONS.map(function (o) { return o.key }).concat(KB_GROUPS.map(function (g) { return g.key }))
}

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

// A clean value for one option, or undefined when it cannot be used.
function clean(option, value) {
    if (option.type === "bool")
        return typeof value === "boolean" ? value : undefined

    if (option.type === "choice")
        return typeof value === "string" && option.oneOf.indexOf(value) >= 0 ? value : undefined

    if (typeof value !== "number" || !isFinite(value))
        return undefined

    var n = Math.max(option.min, Math.min(option.max, value))

    return option.type === "int" ? Math.round(n) : Math.round(n * 1000) / 1000
}

function cleanGroup(group, value) {
    return typeof value === "string" && has(group.choices, value) ? value : undefined
}

// Stored text -> a plain object holding only valid, known entries. Anything
// else (bad JSON, unknown key, wrong type) is ignored, never an error.
function parse(text) {
    var out = {}
    var raw = String(text === undefined || text === null ? "" : text)

    if (raw.length === 0 || raw.length > MAX_JSON)
        return out

    var data

    try {
        data = JSON.parse(raw)
    } catch (e) {
        return out
    }

    if (data === null || typeof data !== "object" || Array.isArray(data))
        return out

    OPTIONS.forEach(function (o) {
        if (has(data, o.key)) {
            var v = clean(o, data[o.key])

            if (v !== undefined)
                out[o.key] = v
        }
    })

    KB_GROUPS.forEach(function (g) {
        if (has(data, g.key)) {
            var v = cleanGroup(g, data[g.key])

            if (v !== undefined)
                out[g.key] = v
        }
    })

    return out
}

// Stable text (fixed key order) so that saving the same values twice gives the
// same file.
function serialize(values) {
    var out = {}

    keys().forEach(function (k) {
        if (values && has(values, k))
            out[k] = values[k]
    })

    return JSON.stringify(out)
}

// A copy with one entry set. An invalid value leaves the values unchanged.
function withValue(values, key, value) {
    var next = {}

    Object.keys(values || {}).forEach(function (k) { next[k] = values[k] })

    var option = optionFor(key)
    var group = groupFor(key)
    var v

    if (option)
        v = clean(option, value)
    else if (group)
        v = cleanGroup(group, value)

    if (v !== undefined)
        next[key] = v

    return next
}

function withoutValue(values, key) {
    var next = {}

    Object.keys(values || {}).forEach(function (k) {
        if (k !== key)
            next[k] = values[k]
    })

    return next
}

function count(values) {
    return Object.keys(values || {}).length
}

// ---------------------------------------------------------------------------
// XKB options

function tokens(text) {
    return String(text || "").split(",").map(function (t) { return t.trim() }).filter(function (t) { return t !== "" })
}

// The `kb_options` text to hand to Hyprland: the options Hyprland has now,
// minus those in a group the person chose a value for, plus that choice. Returns
// null when no group was chosen (leave kb_options alone).
function kbOptions(current, values) {
    var managed = KB_GROUPS.filter(function (g) { return values && has(values, g.key) })

    if (managed.length === 0)
        return null

    var kept = tokens(current).filter(function (token) {
        return !managed.some(function (g) { return token.indexOf(g.prefix) === 0 })
    })

    managed.forEach(function (g) {
        var token = g.choices[values[g.key]]

        if (token && kept.indexOf(token) < 0)
            kept.push(token)
    })

    return kept.join(",")
}

// Which choice of a group the given `kb_options` text shows.
function groupChoice(group, current) {
    var list = tokens(current)

    for (var name in group.choices) {
        if (group.choices[name] !== "" && list.indexOf(group.choices[name]) >= 0)
            return name
    }

    return group.def
}

// ---------------------------------------------------------------------------
// Lua

function luaString(text) {
    return "\"" + String(text)
        .replace(/\\/g, "\\\\")
        .replace(/"/g, "\\\"")
        .replace(/\n/g, "\\n")
        .replace(/\r/g, "\\r") + "\""
}

function luaValue(option, value) {
    if (option.type === "bool") return value ? "true" : "false"
    if (option.type === "choice") return luaString(value)
    return String(value)
}

// A nested Lua table as text, from [{ path, text }]. Keys are sorted so the
// output is stable.
function nest(items) {
    var tree = {}

    items.forEach(function (item) {
        var node = tree

        for (var i = 0; i < item.path.length - 1; i++) {
            if (!has(node, item.path[i]))
                node[item.path[i]] = {}

            node = node[item.path[i]]
        }

        node[item.path[item.path.length - 1]] = { leaf: item.text }
    })

    function render(node) {
        var parts = Object.keys(node).sort().map(function (name) {
            var child = node[name]

            return name + " = " + (has(child, "leaf") ? child.leaf : render(child))
        })

        return "{ " + parts.join(", ") + " }"
    }

    return render(tree)
}

// "hl.config({ ... })" for the stored values, or "" when there is nothing to set.
function configLua(values, currentKbOptions) {
    var items = []

    OPTIONS.forEach(function (o) {
        if (values && has(values, o.key))
            items.push({ path: o.path, text: luaValue(o, values[o.key]) })
    })

    var kb = kbOptions(currentKbOptions, values)

    if (kb !== null)
        items.push({ path: ["input", "kb_options"], text: luaString(kb) })

    return items.length === 0 ? "" : "hl.config(" + nest(items) + ")"
}

// The file loaded from hyprland.lua.
function fileText(values, currentKbOptions) {
    var lua = configLua(values, currentKbOptions)

    return [
        "-- Generated by DynoShell (Settings > Keyboard and Mouse & Touchpad). Do not edit by hand.",
        "-- Only options changed in Settings are listed. Load it from hyprland.lua with:",
        "--   pcall(dofile, \"<this file>\")",
        lua === "" ? "-- (nothing changed yet)" : lua
    ].join("\n") + "\n"
}

// ---------------------------------------------------------------------------
// Reading Hyprland's real values

// Hyprland's names, for `hyprctl getoption`.
function hyprNames() {
    return OPTIONS.map(function (o) { return o.hypr }).concat(["input:kb_options"])
}

// One `hyprctl -j getoption` answer -> the value (number, text) or undefined.
function parseGetOption(text) {
    var data

    try {
        data = JSON.parse(String(text || ""))
    } catch (e) {
        return undefined
    }

    if (data === null || typeof data !== "object")
        return undefined

    if (typeof data.int === "number") return data.int
    if (typeof data.float === "number") return data.float
    if (typeof data.str === "string") return data.str
    if (typeof data.custom === "string") return data.custom

    return undefined
}

// The answers of one `hyprctl -j getoption` call per line, in the order of
// `names` -> { hyprName: value }. A line that is empty or unreadable is skipped
// (that option is simply unknown).
function parseSnapshot(text, names) {
    var out = {}
    var lines = String(text || "").split("\n")

    ;(names || []).forEach(function (name, i) {
        var value = parseGetOption(lines[i])

        if (value !== undefined)
            out[name] = value
    })

    return out
}

// What a control should show: the stored value, else Hyprland's real value,
// else Hyprland's default.
function effective(values, hyprValues) {
    var out = {}
    var hypr = hyprValues || {}

    OPTIONS.forEach(function (o) {
        var v

        if (values && has(values, o.key))
            v = values[o.key]
        else if (has(hypr, o.hypr))
            v = o.type === "bool" ? hypr[o.hypr] === 1 || hypr[o.hypr] === true
                : o.type === "choice" ? clean(o, hypr[o.hypr])
                : clean(o, Number(hypr[o.hypr]))

        out[o.key] = v === undefined ? o.def : v
    })

    KB_GROUPS.forEach(function (g) {
        out[g.key] = values && has(values, g.key)
            ? values[g.key]
            : groupChoice(g, has(hypr, "input:kb_options") ? hypr["input:kb_options"] : "")
    })

    return out
}

// `list` with the item at `from` moved to `to` (both clamped to the list), as
// a new array; the list itself is not changed. Used to drop a dragged
// keyboard layout at a new place in one change.
function movedTo(list, from, to) {
    var next = (list || []).slice()

    if (from < 0 || from >= next.length)
        return next

    var target = Math.max(0, Math.min(next.length - 1, Math.round(Number(to) || 0)))
    var item = next.splice(from, 1)[0]

    next.splice(target, 0, item)
    return next
}
