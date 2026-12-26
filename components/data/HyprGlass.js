.pragma library
.import "../theme/ThemeTints.js" as ThemeTints
.import "Quote.js" as Quote
.import "WindowOptions.js" as WindowOptions

// The glass of HyprGlass, a Hyprland plugin by hyprnux (Settings > Liquid Glass;
// R79). Pure data and functions, unit-tested.
//
// A person installs it with hyprpm. DynoShell does not ship it: it loads a copy
// of what hyprpm built (plugins/hyprglass/hyprglass.sh) and tells it what the
// glass looks like. Without it LiquidGlass.js uses Hyprland's own acrylic blur.
//
// Names, defaults and presets are those of HyprGlass 1.3 (README.md,
// src/BuiltInPresets.hpp). The key of a row is the plugin's own name for it.
//
// In the plugin the values of a preset win over single options, so a preset with
// one change of the person's cannot be said as "that preset, and this option".
// Every value is sent instead, for the dark and the light theme, and "no preset"
// with them (NO_PRESET): then only these count, at once and without a reload.
//
//   theme     the value is another one in the light theme
//   needs     { key: value or [values] }; needsMore: a key that must be above 0
//   the rest  as in WindowOptions.js

// The plugin's own word for it. It shows a warning on the screen for any other
// name that it does not know.
var NO_PRESET = "default"

// The tag that keeps the glass off a window.
var TAG_OFF = "hyprglass_disabled"

// Where the rows stand: MAIN first, then one fold for each of these.
var GROUPS = [
    { id: "rim", heading: "How the rim bends", icon: "size" },
    { id: "light", heading: "Light on the rim", icon: "sun" },
    { id: "colour", heading: "Colour and blur", icon: "palette" },
    { id: "behind", heading: "What shows through", icon: "eye" },
    { id: "text", heading: "Readable text", icon: "text" }
]

var OPTIONS = [
    { key: "blur_strength", type: "real", min: 0, max: 10, usual: 4, step: 0.1, def: 2, group: "main",
      title: "Blur behind the glass", icon: "opacity", help: "0 is clear glass.", words: "blur strength frosted soft" },
    { key: "refraction_strength", type: "real", min: 0, max: 12, usual: 8, step: 0.1, def: 0.6, group: "main",
      title: "Bending at the rim", icon: "layers", words: "refraction lens distort warp" },
    { key: "chromatic_aberration", type: "real", min: 0, max: 5, usual: 2, step: 0.05, percent: true, def: 0.5, group: "main",
      title: "Rainbow at the rim", icon: "palette", words: "chromatic aberration dispersion prism colours" },
    { key: "edge_thickness", type: "real", min: 0, max: 0.5, usual: 0.15, step: 0.002, percent: true, decimals: 1, def: 0.06, group: "main", needs: { edge_thickness_px: 0 },
      title: "Width of the rim", icon: "size", help: "Of the shorter side of the window.", words: "edge thickness bezel" },
    { key: "bevel_strength", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "main",
      title: "Thin line of light", icon: "size", help: "Along the edge, like a cut in the glass.", words: "bevel border line" },
    { key: "fresnel_strength", type: "real", min: 0, max: 2, usual: 1, step: 0.01, percent: true, def: 0.6, group: "main",
      title: "Shine of the rim", icon: "sun", words: "fresnel edge glow" },
    { key: "specular_strength", type: "real", min: 0, max: 2, usual: 1, step: 0.01, percent: true, def: 0.8, group: "main",
      title: "Reflected light", icon: "sun", words: "specular highlight shine" },
    { key: "tint_color", type: "colour", theme: true, def: "#8899AA/13", group: "main",
      title: "Tint of the glass", words: "tint colour color smoked" },
    { key: "brightness", type: "real", min: 0.1, max: 3, usual: 1.6, step: 0.01, percent: true, theme: true, def: { dark: 0.82, light: 1.12 }, group: "main",
      title: "Brightness behind the glass", icon: "brightness", words: "light dark" },

    { key: "refraction_flow", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "rim",
      title: "Bend along the edge", icon: "layers", help: "0 % pulls to the middle of the window, 100 % along its edges.", words: "refraction flow direction" },
    { key: "refraction_spread", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 1, group: "rim",
      title: "How deep the bend reaches", icon: "layers", help: "0 % only the rim, 100 % the whole window.", words: "refraction spread flat centre" },
    { key: "lens_distortion", type: "real", min: 0, max: 2, usual: 1, step: 0.01, percent: true, def: 0.5, group: "rim",
      title: "Bulge in the middle", icon: "search", words: "lens distortion dome magnify" },
    { key: "edge_thickness_px", type: "real", min: 0, max: 200, usual: 60, step: 1, def: 0, group: "rim",
      title: "Rim of the same width everywhere", icon: "size", unit: " px", help: "Above 0 it counts instead of the width that grows with the window.", words: "edge thickness pixels" },
    { key: "edge_height", type: "real", min: 0, max: 500, usual: 60, step: 1, def: 0, group: "rim",
      title: "Lens edge", icon: "size", unit: " px", help: "The height of a crisp, thick edge around a flat middle. 0 is the soft edge.", words: "edge height lens thick pane" },
    { key: "fresnel_reflection", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "rim", needsMore: "edge_height",
      title: "The edge mirrors what is around", icon: "swap", words: "fresnel reflection mirror" },

    { key: "fresnel_tint", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "light",
      title: "Shine takes the colours behind", icon: "palette", words: "fresnel tint" },
    { key: "fresnel_color", type: "colour", def: "#FFFFFF/0", group: "light",
      title: "Colour of the shine", help: "How much it replaces white is its opacity.", words: "fresnel color" },
    { key: "specular_angle", type: "real", min: 0, max: 360, step: 5, def: 0, group: "light",
      title: "Where the reflected light comes from", icon: "sun", unit: "°", help: "0 is the top, 90 the right.", words: "specular angle direction" },
    { key: "bevel_size", type: "real", min: 0, max: 40, usual: 20, step: 0.5, def: 6, group: "light", needsMore: "bevel_strength",
      title: "Width of the thin line", icon: "size", unit: " px", words: "bevel size" },
    { key: "bevel_angle", type: "real", min: 0, max: 360, step: 5, def: 315, group: "light", needsMore: "bevel_strength",
      title: "Where the thin line is lit from", icon: "sun", unit: "°", words: "bevel angle direction" },
    { key: "bevel_shadow", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "light", needsMore: "bevel_strength",
      title: "Shade on its far side", icon: "shadow", words: "bevel shadow dark" },
    { key: "bevel_tint", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "light", needsMore: "bevel_strength",
      title: "The thin line takes the colours behind", icon: "palette", words: "bevel tint" },
    { key: "bevel_color", type: "colour", def: "#FFFFFF/0", group: "light", needsMore: "bevel_strength",
      title: "Colour of the thin line", help: "How much it replaces white is its opacity.", words: "bevel color" },
    { key: "focus_light", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "light",
      title: "Light around the focused window", icon: "focus", words: "focus light active" },
    { key: "focus_light_color", type: "colour", def: "#FFFFFF/0", group: "light", needsMore: "focus_light",
      title: "Colour of that light", help: "How much it replaces white is its opacity.", words: "focus light color" },

    { key: "blur_iterations", type: "int", min: 1, max: 5, def: 3, group: "colour",
      title: "Blur passes", icon: "repeat", help: "More is smoother, and more work.", words: "blur iterations quality" },
    { key: "noise_strength", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "colour",
      title: "Grain in the glass", icon: "opacity", words: "noise frosted specks" },
    { key: "contrast", type: "real", min: 0, max: 3, usual: 1.5, step: 0.01, percent: true, theme: true, def: { dark: 0.9, light: 0.92 }, group: "colour",
      title: "Contrast behind the glass", icon: "brightness", words: "contrast" },
    { key: "saturation", type: "real", min: 0, max: 3, usual: 1.5, step: 0.01, percent: true, theme: true, def: { dark: 0.8, light: 0.85 }, group: "colour",
      title: "Strength of the colours", icon: "palette", help: "0 % is grey.", words: "saturation grey" },
    { key: "vibrancy", type: "real", min: 0, max: 2, usual: 1, step: 0.01, percent: true, theme: true, def: { dark: 0.15, light: 0.12 }, group: "colour",
      title: "Livelier colours", icon: "palette", words: "vibrancy" },
    { key: "vibrancy_darkness", type: "real", min: 0, max: 5, usual: 1, step: 0.01, percent: true, theme: true, def: 0, group: "colour", needsMore: "vibrancy",
      title: "Livelier colours spare dark areas", icon: "palette", words: "vibrancy darkness" },
    { key: "adaptive_dim", type: "real", min: 0, max: 2, usual: 1, step: 0.01, percent: true, theme: true, def: { dark: 0.4, light: 0 }, group: "colour",
      title: "Darken what is bright", icon: "brightness", words: "adaptive dim" },
    { key: "adaptive_boost", type: "real", min: 0, max: 2, usual: 1, step: 0.01, percent: true, theme: true, def: { dark: 0, light: 0.4 }, group: "colour",
      title: "Brighten what is dark", icon: "brightness", words: "adaptive boost" },
    { key: "glass_opacity", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 1, group: "colour",
      title: "Strength of the glass", icon: "opacity", help: "Lower mixes in the sharp desktop.", words: "glass opacity" },

    { key: "xray", type: "bool", def: false, group: "behind",
      title: "Only the wallpaper shows through the windows", icon: "eye", help: "And not the windows in between.", words: "xray x-ray" },
    { key: "frost", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "behind", needs: { xray: false },
      title: "Frost over other windows", icon: "opacity", help: "More blur where a window is behind, clear over the wallpaper.", words: "frost blur windows" },
    { key: "frost_blur", type: "real", min: 0.5, max: 10, usual: 4, step: 0.1, def: 3, group: "behind", needs: { xray: false }, needsMore: "frost",
      title: "Blur of the frost", icon: "opacity", words: "frost blur" },
    { key: "self_sample", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "behind",
      title: "The window glows through its own glass", icon: "windows", help: "Its own colours are mixed into the blur.", words: "self sample aura" },

    { key: "adaptive_mode", type: "choice", oneOf: ["pixel", "uniform", "local"], choices: [["pixel", "No"], ["uniform", "Evenly"], ["local", "Only where needed"]], def: "pixel", group: "text",
      title: "Keep text readable on the glass", icon: "text", help: "A layer comes over the glass when what is behind it gets in the way of the text.", words: "adaptive contrast legible accessibility" },
    { key: "adaptive_contrast", type: "real", min: 0, max: 21, usual: 12, step: 0.5, def: 0, group: "text", needs: { adaptive_mode: ["uniform", "local"] },
      title: "How readable", icon: "text", help: "As a contrast: 3 is enough for large text, 4.5 for all, 7 is strict. 0 is off.", words: "adaptive contrast ratio wcag" },
    { key: "adaptive_spread", type: "real", min: 16, max: 2000, usual: 600, step: 10, def: 200, group: "text", needs: { adaptive_mode: "local" },
      title: "How wide the layer fades", icon: "size", unit: " px", words: "adaptive spread" },
    { key: "adaptive_floor", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0, group: "text",
      title: "The layer at least", icon: "opacity", words: "adaptive floor" },
    { key: "adaptive_ceiling", type: "real", min: 0, max: 1, step: 0.01, percent: true, def: 0.9, group: "text", needs: { adaptive_mode: ["uniform", "local"] },
      title: "The layer at most", icon: "opacity", words: "adaptive ceiling" },
    { key: "adaptive_color", type: "colour", theme: true, def: { dark: "#0F0F17", light: "#F5F5FA" }, group: "text",
      title: "Colour of the layer", words: "adaptive color" },
    { key: "text_color", type: "colour", theme: true, def: { dark: "#F5F5FA", light: "#0F0F17" }, group: "text", needs: { adaptive_mode: ["uniform", "local"] },
      title: "Colour of the text it is for", words: "text color" }
]

// The plugin's presets, as the values that differ from its defaults.
var PRESETS = [
    { id: "pomme", label: "Pomme", help: "Close to Apple's: a thin bending rim and a soft light.",
      all: { blur_strength: 1, blur_iterations: 2, refraction_strength: 2, refraction_flow: 1, chromatic_aberration: 0, fresnel_strength: 0.1, specular_strength: 0.4,
          bevel_strength: 0.5, bevel_size: 4, bevel_tint: 0.5, edge_thickness: 0.024, lens_distortion: 0 },
      dark: { brightness: 1.1, saturation: 1, vibrancy: 0, adaptive_dim: 0, tint_color: "#1A1A1A/29" },
      light: { brightness: 0.8, contrast: 1, saturation: 1, vibrancy: 0, adaptive_boost: 0, tint_color: "#FFFFFF/42" } },
    { id: "glass", label: "Glass block", help: "Thick glass that bends a lot and splits the light.",
      all: { blur_strength: 1, blur_iterations: 2, lens_distortion: 0.3, refraction_strength: 8, fresnel_strength: 0.4 },
      dark: { adaptive_dim: 0.3, tint_color: "#FFFFFF/0" },
      light: { adaptive_boost: 0.3, tint_color: "#FFFFFF/0" } },
    { id: "clear", label: "Clear pane", help: "No blur at all, only a light rim.",
      all: { blur_strength: 0, refraction_strength: 0.3, chromatic_aberration: 0.2, fresnel_strength: 0.3, specular_strength: 0.4 }, dark: {}, light: {} },
    { id: "subtle", label: "Subtle", help: "A little blur, and hardly a rim.",
      all: { blur_strength: 1, refraction_strength: 0.3, chromatic_aberration: 0.2, fresnel_strength: 0.3, specular_strength: 0.4 }, dark: {}, light: {} },
    { id: "high_contrast", label: "Strong contrast", help: "Deep colours and a strong tint. The easiest to read on.",
      all: { blur_strength: 1.2, blur_iterations: 2, refraction_strength: 1.2, chromatic_aberration: 0.25, fresnel_strength: 0.3 },
      dark: { contrast: 1.14, saturation: 0.92, vibrancy: 0.5, vibrancy_darkness: 0.2, adaptive_dim: 0.25, tint_color: "#02142A/66" },
      light: { brightness: 1, saturation: 0.8, vibrancy_darkness: 5, adaptive_boost: 0.15, tint_color: "#C2CDDB/20" } }
]

var FIRST = PRESETS[0].id
var THEMES = ["dark", "light"]

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

function option(key) {
    return OPTIONS.filter(function (o) { return o.key === key })[0] || null
}

function preset(id) {
    return PRESETS.filter(function (p) { return p.id === id })[0] || null
}

function rowsOf(group) {
    return OPTIONS.filter(function (o) { return o.group === group })
}

function themeOf(dark) {
    return dark ? "dark" : "light"
}

// ---------------------------------------------------------------------------
// Reading and changing: { preset, all, dark, light }, the changes over a preset

// Every value of a preset in one theme.
function presetValues(id, dark) {
    var from = preset(id) || preset(FIRST)
    var theme = themeOf(dark)
    var out = {}

    OPTIONS.forEach(function (o) {
        out[o.key] = has(from[theme], o.key) ? from[theme][o.key] : has(from.all, o.key) ? from.all[o.key]
            : o.theme && o.def !== null && typeof o.def === "object" ? o.def[theme] : o.def
    })

    return out
}

// Only what is known, valid and not what the preset has anyway.
function clean(raw) {
    var from = raw !== null && typeof raw === "object" && !Array.isArray(raw) ? raw : {}
    var out = { preset: preset(from.preset) !== null ? from.preset : FIRST, all: {}, dark: {}, light: {} }

    OPTIONS.forEach(function (o) {
        (o.theme ? THEMES : ["all"]).forEach(function (part) {
            var held = from[part]

            if (held === null || typeof held !== "object" || !has(held, o.key))
                return

            var value = WindowOptions.clean(o, held[o.key])

            if (value !== undefined && value !== presetValues(out.preset, part !== "light")[o.key])
                out[part][o.key] = value
        })
    })

    return out
}

function changedKeys(pane) {
    return OPTIONS.filter(function (o) { return ["all"].concat(THEMES).some(function (part) { return has(pane[part], o.key) }) }).map(function (o) { return o.key })
}

// What is stored, or undefined when it is the first preset as it is.
function stored(pane) {
    var out = {}

    if (pane.preset !== FIRST)
        out.preset = pane.preset
    ;["all"].concat(THEMES).forEach(function (part) {
        if (Object.keys(pane[part]).length > 0)
            out[part] = pane[part]
    })

    return Object.keys(out).length > 0 ? out : undefined
}

// Every value of the glass in one theme.
function valuesOf(pane, dark) {
    var out = presetValues(pane.preset, dark)

    ;["all", themeOf(dark)].forEach(function (part) {
        Object.keys(pane[part]).forEach(function (key) { out[key] = pane[part][key] })
    })

    return out
}

// What was changed, as this theme shows it: { key: value }.
function changes(pane, dark) {
    var out = {}

    ;["all", themeOf(dark)].forEach(function (part) {
        Object.keys(pane[part]).forEach(function (key) { out[key] = pane[part][key] })
    })

    return out
}

// `undefined` is the preset's value again. A colour or a brightness is kept
// for the theme that is on: what suits dark windows is too much on light ones.
function withValue(pane, key, value, dark) {
    var next = JSON.parse(JSON.stringify(pane))
    var o = option(key)

    if (o === null)
        return next

    var part = o.theme ? themeOf(dark) : "all"

    if (value === undefined)
        delete next[part][key]
    else
        next[part][key] = value

    return clean(next)
}

// The preset as it is, for a list of rows (all of them, in both themes).
function without(pane, keys) {
    var next = JSON.parse(JSON.stringify(pane))

    ;["all"].concat(THEMES).forEach(function (part) {
        keys.forEach(function (key) { delete next[part][key] })
    })

    return next
}

function isOwn(pane) {
    return changedKeys(pane).length > 0
}

// Whether a row does something with the values there are now.
function inUse(o, values) {
    return WindowOptions.met(o.needs, values) && (o.needsMore === undefined || values[o.needsMore] > 0)
}

// The glass as a small picture draws it (GlassPicture.qml), which knows the panes
// of the Island: { look, haze }. Close enough to tell one from another.
function picture(values) {
    var tint = ThemeTints.parseSpec(values.tint_color)
    var strong = tint !== null ? tint.opacity / 100 : 0

    function percent(value, least) {
        return Math.round(Math.max(least || 0, Math.min(100, value)))
    }

    return {
        look: {
            glassEnabled: true, glassReadable: false, glassClearness: percent(100 - strong * 80), glassPopupClearness: percent(100 - strong * 80),
            glassColour: strong > 0 ? values.tint_color.replace(/\/\d+$/, "") : "theme", glassColourStrength: strong > 0 ? percent(30 + strong * 150) : 0,
            glassGrain: percent(values.noise_strength * 100), glassLight: percent(values.fresnel_strength * 60 + values.specular_strength * 25 + values.bevel_strength * 60),
            glassLightAngle: Math.min(355, values.bevel_strength > 0 ? values.bevel_angle : values.specular_angle), glassFarLight: 55,
            glassRimWidth: Math.round(Math.max(50, Math.min(300, values.edge_thickness * 2000))), glassRimColour: "white",
            glassThickness: percent(values.refraction_strength * 11 + values.lens_distortion * 20), glassRainbow: percent(values.chromatic_aberration * 100)
        },
        haze: Math.min(2, values.blur_strength)
    }
}

// The same for the picture at the top of the page: the blur behind a window, in
// the words of WindowOptions.js.
function blurOf(values) {
    return { windowBlur: values.blur_strength > 0, blurSize: values.blur_strength * 4, blurPasses: 1, blurVibrancy: values.saturation - 1 + values.vibrancy,
        blurBrightness: values.brightness, blurContrast: values.contrast }
}

// ---------------------------------------------------------------------------
// What is sent to Hyprland

function valueLua(o, value, context) {
    if (o.type === "colour") {
        var rgba = /^rgba\(([0-9a-f]{8})\)$/.exec(ThemeTints.hyprColour(value, context))

        return "0x" + (rgba !== null ? rgba[1] : "ffffff00")
    }
    // It is a number in the plugin.
    if (o.key === "xray")
        return value ? "1" : "0"

    return o.type === "choice" ? Quote.lua(value) : String(value)
}

function tableLua(values, context) {
    return "{ " + OPTIONS.map(function (o) { return o.key + " = " + valueLua(o, values[o.key], context) }).join(", ") + " }"
}

// The lines for the options file and for `hyprctl eval`. Where the plugin is not
// loaded they do nothing. `more`: lines that only count with it. The last one
// makes Hyprland draw its windows again: the plugin keeps the blur it made until
// something moves.
function lua(pane, dark, context, more) {
    return ["if hl.plugin.hyprglass then",
        "hl.plugin.hyprglass.config({ manage_window_blur = true, default_preset = " + Quote.lua(NO_PRESET) + ", default_theme = " + Quote.lua(themeOf(dark))
            + ", dark = " + tableLua(valuesOf(pane, true), context) + ", light = " + tableLua(valuesOf(pane, false), context) + " })"
    ].concat(more || [], ["hl.config({ decoration = { rounding = hl.get_config(\"decoration.rounding\") } })", "end"])
}

// Whether it draws at all. Apart from the rest, and sent with the options: a mode
// that is laid over them (LiquidGlass.overrides) turns it off for a while.
function onLua() {
    return "if hl.plugin.hyprglass then hl.plugin.hyprglass.config({ enabled = true }) end"
}

// While Liquid glass is off the plugin DynoShell loaded stays, and does nothing.
// Only in this session: at the next login it is not loaded, and a HyprGlass of
// the person's own is not to be turned off.
function idleLua(session) {
    return "if hl.plugin.hyprglass and os.getenv(\"HYPRLAND_INSTANCE_SIGNATURE\") == " + Quote.lua(session) + " then hl.plugin.hyprglass.config({ enabled = false }) end"
}

// ---------------------------------------------------------------------------
// What plugins/hyprglass/hyprglass.sh says

// "loading", "ready ours|own", "waiting", "missing", "problem <kind> <words>"
// -> { phase, ours, problem }, or null for another line.
function progress(line) {
    var words = String(line).trim().split(" ")
    var rest = words.slice(2).join(" ")

    function at(phase, problem) {
        return { phase: phase, ours: words[0] === "ready" && words[1] === "ours", problem: problem || "" }
    }

    if (words[0] === "loading" || words[0] === "waiting" || words[0] === "missing")
        return at(words[0])
    if (words[0] === "ready")
        return at("on")
    if (words[0] !== "problem")
        return null

    if (words[1] === "version")
        return at("problem", "The HyprGlass that hyprpm has was built for another Hyprland. Run \"hyprpm update\" in a terminal, then try again.")
    if (words[1] === "failed")
        return at("problem", "hyprpm could not build HyprGlass. Run \"hyprpm update\" in a terminal to see why.")
    if (words[1] === "crashed")
        return at("problem", "Hyprland stopped while HyprGlass was in it, so it was not started again. Try again if something else was the cause.")
    if (words[1] === "hyprland")
        return at("problem", "Hyprland does not answer.")
    if (words[1] === "paused")
        return at("problem", "HyprGlass does not work with this Hyprland" + (rest ? ": " + rest : "") + ". Run \"hyprpm update\" in a terminal, then log in again.")

    return at("problem", "Hyprland did not take HyprGlass: " + (rest || "no answer"))
}

// Each opens the tab, not its row: which rows there are depends on the plugin,
// and on each other.
function searchEntries() {
    return OPTIONS.map(function (o) {
        return { page: "liquidglass", title: o.title, keywords: "liquid glass hyprglass " + o.words, top: true, tab: "glass" }
    })
}
