.pragma library

// Window options of Hyprland that Settings > Windows can set, and how their
// real values and limits are read. Pure data and functions, unit-tested.
//
// Names, ranges and defaults come from Hyprland's source
// (src/config/values/ConfigValues.cpp). A range here is the widest one of the
// supported versions (0.55+); the running Hyprland's own limits are read with
// `hyprctl descriptions` and used for the sliders and for what is written.
//
// `since`: the first Hyprland version with the option (none: 0.55 has it).

// "decoration:shadow:color" -> ["decoration", "shadow", "color"], and
// "general:col.active_border" -> ["general", "col", "active_border"].
function pathOf(hypr) {
    return String(hypr).replace(/-/g, "_").split(/[:.]/)
}

var OPTIONS = [
    // Look
    { key: "gapsIn", hypr: "general:gaps_in", type: "int", min: 0, max: 500, usual: 60, def: 5 },
    { key: "gapsOut", hypr: "general:gaps_out", type: "int", min: 0, max: 500, usual: 100, def: 20 },
    { key: "borderSize", hypr: "general:border_size", type: "int", min: 0, max: 20, def: 1 },
    { key: "rounding", hypr: "decoration:rounding", type: "int", min: 0, max: 100, def: 0 },
    { key: "windowBlur", hypr: "decoration:blur:enabled", type: "bool", def: true },
    { key: "windowShadow", hypr: "decoration:shadow:enabled", type: "bool", def: true },
    { key: "dimInactive", hypr: "decoration:dim_inactive", type: "bool", def: false },
    { key: "dimStrength", hypr: "decoration:dim_strength", type: "real", min: 0, max: 1, def: 0.5 },
    { key: "inactiveOpacity", hypr: "decoration:inactive_opacity", type: "real", min: 0.1, max: 1, def: 1 },

    // Layout and behaviour. A layout Hyprland uses that is not in the list (a
    // Lua one) is shown by its name.
    { key: "windowLayout", hypr: "general:layout", type: "choice", oneOf: ["dwindle", "master", "scrolling", "monocle"], other: true, def: "dwindle" },
    { key: "dwindlePreserveSplit", hypr: "dwindle:preserve_split", type: "bool", def: false },
    { key: "dwindleSmartSplit", hypr: "dwindle:smart_split", type: "bool", def: false },
    { key: "dwindleForceSplit", hypr: "dwindle:force_split", type: "int", min: 0, max: 2, def: 0 },
    { key: "masterNewStatus", hypr: "master:new_status", type: "choice", oneOf: ["master", "slave", "inherit"], def: "slave" },
    { key: "masterOrientation", hypr: "master:orientation", type: "choice", oneOf: ["left", "right", "top", "bottom", "center"], def: "left" },
    { key: "masterSize", hypr: "master:mfact", type: "real", min: 0.05, max: 0.95, def: 0.55 },
    { key: "focusOnActivate", hypr: "misc:focus_on_activate", type: "bool", def: false },
    { key: "resizeOnBorder", hypr: "general:resize_on_border", type: "bool", def: false },
    { key: "snapFloating", hypr: "general:snap:enabled", type: "bool", def: false }
]

OPTIONS.forEach(function (o) { o.path = pathOf(o.hypr) })

function has(object, key) {
    return object !== null && object !== undefined && Object.prototype.hasOwnProperty.call(object, key)
}

function option(key) {
    for (var i = 0; i < OPTIONS.length; i++)
        if (OPTIONS[i].key === key)
            return OPTIONS[i]

    return null
}

// ---------------------------------------------------------------------------
// Reading `hyprctl descriptions`

// One value as it stands after `"current":` on its line. A text is taken
// between its first and last quote: Hyprland does not escape backslashes or
// quotes in it (a window class pattern has both), so the whole answer is not
// always valid JSON.
function readValue(raw) {
    var text = String(raw).trim().replace(/,$/, "").trim()

    if (text === "true" || text === "false")
        return { type: "bool", value: text === "true" }

    if (/^\[.*\]$/.test(text)) {
        var parts = text.slice(1, -1).split(",").map(Number)

        return parts.length === 2 && parts.every(isFinite) ? { type: "vec2", value: parts } : null
    }

    if (text.charAt(0) === "\"") {
        var inner = text.slice(1, text.length > 1 && text.charAt(text.length - 1) === "\"" ? -1 : text.length)

        return { type: "text", value: inner === "[[EMPTY]]" ? "" : inner }
    }

    var n = text === "" || text === "null" ? NaN : Number(text)

    return isFinite(n) ? { type: "number", value: n } : null
}

// The whole answer -> { "decoration:rounding": { type, value, def, min, max } },
// or null when nothing could be read (then Hyprland's options are unknown).
function parseDescriptions(text) {
    var out = {}
    var found = false
    var entry = null

    String(text || "").split("\n").forEach(function (line) {
        var m = /^\s*"(name|default|current|min|max)":\s*(.*)$/.exec(line)

        if (!m)
            return

        var read = readValue(m[2])

        if (m[1] === "name") {
            entry = null

            if (read !== null && read.type === "text" && /^[a-z0-9_:.-]+$/i.test(read.value)) {
                entry = { type: "", value: undefined, def: undefined, min: null, max: null }
                out[read.value] = entry
                found = true
            }
        } else if (entry !== null && read !== null) {
            if (m[1] === "min" || m[1] === "max")
                entry[m[1]] = read.type === "number" ? read.value : null
            else {
                entry[m[1] === "current" ? "value" : "def"] = read.value
                entry.type = read.type
            }
        }
    })

    return found ? out : null
}

// The current values alone: { "decoration:rounding": 12 }.
function currentValues(info) {
    var out = {}

    Object.keys(info || {}).forEach(function (name) {
        if (info[name].value !== undefined)
            out[name] = info[name].value
    })

    return out
}

// Gaps come as "5 5 5 5" (top right bottom left): the first number is the one
// shown when a single number is wanted.
function firstNumber(value) {
    if (typeof value === "number")
        return value

    var m = /^\s*(-?[0-9]+(?:\.[0-9]+)?)/.exec(String(value === undefined || value === null ? "" : value))

    return m ? Number(m[1]) : NaN
}

// ---------------------------------------------------------------------------
// What the running Hyprland supports

// `info` is what parseDescriptions gave (null: not read yet). Without it only
// options that every supported version has count as supported.
function supported(o, info) {
    if (!o)
        return false

    return info ? has(info, o.hypr) : !o.since
}

// The range a slider and the written value may use: Hyprland's own limits
// inside the ones above.
function limits(o, info) {
    var lo = o.min
    var hi = o.max

    if (info && has(info, o.hypr)) {
        if (info[o.hypr].min !== null) lo = Math.max(lo, info[o.hypr].min)
        if (info[o.hypr].max !== null) hi = Math.min(hi, info[o.hypr].max)
    }

    return lo < hi ? { min: lo, max: hi } : { min: o.min, max: o.max }
}

// How far a slider goes: the usual range, or more when the value is past it.
function sliderMax(o, info, value) {
    var hi = limits(o, info).max

    return o.usual === undefined ? hi : Math.min(hi, Math.max(o.usual, typeof value === "number" ? value : 0))
}
