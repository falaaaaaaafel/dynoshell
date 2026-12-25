.pragma library
.import "HyprGlass.js" as HyprGlass
.import "WindowAnimations.js" as WindowAnimations
.import "WindowOptions.js" as WindowOptions
.import "WindowRules.js" as WindowRules
.import "WindowStyles.js" as WindowStyles

// Liquid glass for app windows (Settings > Liquid Glass; R79). Pure data and
// functions, unit-tested.
//
// While it is on it has the whole look of windows: gaps, corners, borders,
// shadow, glow, how see-through they are and the glass itself. Settings >
// Window Look then rests, and what is set there is kept, untouched, for when
// Liquid glass is turned off.
//
// The two are never laid over each other. `laid` takes the person's options
// and gives the ones to send: with the look of Window Look, or with the look
// from here in its place. So there is nothing to put back, in whatever order
// Liquid glass, Gaming, Power saver and a reload of Hyprland come and go.
//
// The glass itself comes from one of two places. HyprGlass, a plugin a person
// installs with hyprpm, bends the light best (HyprGlass.js); without it, or when
// it is not wanted, it is Hyprland's own acrylic blur (0.57; before that a blur).
// `plugin` below is true while HyprGlass draws it.

// The tabs of Window Look that Liquid glass takes over. Title bars stay as they are.
var TABS = ["look", "borders", "shadow", "blur"]

// What makes it this glass; not for a person to change here.
var FIXED = { windowBlur: true, blurKind: 8 }

// With HyprGlass: Hyprland's blur is then only for what the plugin leaves out,
// title bars above all, and is the plain one.
var FIXED_PLUGIN = { windowBlur: true, blurKind: 0 }

// HyprGlass only works with a shadow in Hyprland's drawing, and turns shadows on
// by itself. Who wants none gets one that cannot be seen; in the words of a mode
// (WindowModes.js) that is one smaller than the window, behind it.
var FAINT = { "decoration.shadow.range": 0, "decoration.shadow.scale": 0.01 }
var NO_SHADOW = { windowShadow: true, shadowRange: 0, shadowColours: { colours: ["#000000/0"], angle: 0 }, shadowColoursInactive: { colours: ["#000000/0"], angle: 0 } }

// The animations of Window Look: borders, shadows and glows that turn.
var TURNING = ["borderangle", "shadowangle", "glowangle"]

function has(object, key) {
    return Object.prototype.hasOwnProperty.call(object, key)
}

function copy(value) {
    return JSON.parse(JSON.stringify(value))
}

// Every option it takes over.
var KEYS = WindowStyles.KEYS.filter(function (key) {
    var option = WindowOptions.option(key)

    return option !== null && TABS.indexOf(WindowOptions.sectionOf(option.section).tab) >= 0
})

// Rows about another kind of glass (ripples, a jar of water, ...).
function otherGlass(option) {
    return option.needs !== undefined && has(option.needs, "blurKind") && option.needs.blurKind !== FIXED.blurKind
}

// The look it starts with: the window style of the same name, and Hyprland's
// default for what that leaves open, so that it is the same on every computer.
// One side of a gap follows the gap of all sides until it is set.
var DEFAULTS = (function () {
    var from = WindowStyles.valuesOf(WindowStyles.STYLES.filter(function (s) { return s.id === "liquid" })[0])
    var out = {}

    KEYS.forEach(function (key) {
        var option = WindowOptions.option(key)

        if (has(FIXED, key))
            out[key] = FIXED[key]
        else if (has(from, key))
            out[key] = from[key]
        else if (option.part !== "sides" && !otherGlass(option))
            out[key] = option.def
    })

    return out
})()

// The rows of the Glass tab, and the ones folded away under them.
var MAIN = ["activeOpacity", "inactiveOpacity", "acrylicClarity", "acrylicRefraction", "acrylicBulb", "acrylicAberration", "acrylicTint", "blurSize", "blurVibrancy", "blurBrightness"]
var MORE = ["fullscreenOpacity", "blurPasses", "blurContrast", "blurNoise", "blurVibrancyDark", "blurIgnoreOpacity", "blurProportional", "blurXray"]

// What a ready-made glass sets. Gaps, corners, borders and shadow stay.
var GLASS = MAIN.concat(MORE)

// The part of it that counts with HyprGlass too.
var OPACITY = ["activeOpacity", "inactiveOpacity", "fullscreenOpacity"]

var LOOKS = [
    { id: "regular", label: "Regular", help: "Clear, and it bends what is behind its rim.", values: {} },
    { id: "clear", label: "Clear", help: "Hardly there. For a calm wallpaper.",
      values: { activeOpacity: 0.72, inactiveOpacity: 0.6, acrylicClarity: 0.85, acrylicRefraction: 40, blurSize: 3, blurPasses: 2 } },
    { id: "soft", label: "Soft", help: "Milky, and the easiest to read on.",
      values: { activeOpacity: 0.92, inactiveOpacity: 0.86, acrylicClarity: 0.15, acrylicRefraction: 20, acrylicAberration: 0.02, blurSize: 10 } },
    { id: "thick", label: "Thick", help: "A deep rim that bends a lot.",
      values: { acrylicRefraction: 48, acrylicBulb: 90, acrylicClarity: 0.6 } },
    { id: "prism", label: "Prism", help: "Its rim splits the light into colours.",
      values: { acrylicRefraction: 44, acrylicAberration: 0.18, acrylicClarity: 0.6, blurVibrancy: 0.6 } },
    { id: "smoked", label: "Smoked", help: "Dark glass for bright wallpapers.",
      values: { activeOpacity: 0.86, inactiveOpacity: 0.78, acrylicTint: "black/40", blurBrightness: 0.75 } }
]

// ---------------------------------------------------------------------------
// Reading and changing: { on, battery, builtin, look, turning, pane, own }
//   builtin   the person wants Hyprland's own glass, also when HyprGlass is there
//   pane      what HyprGlass draws (HyprGlass.js), and `own` the one of the
//             person's that was there before a ready-made one was put on

function settable(key) {
    return KEYS.indexOf(key) >= 0 && !has(FIXED, key) && !otherGlass(WindowOptions.option(key))
}

// Only what is known, valid and not the same as the default.
function cleanLook(raw) {
    var out = {}

    if (raw === null || typeof raw !== "object" || Array.isArray(raw))
        return out

    KEYS.forEach(function (key) {
        if (!settable(key) || !has(raw, key))
            return

        var value = WindowOptions.clean(WindowOptions.option(key), raw[key])

        if (value !== undefined && !(has(DEFAULTS, key) && WindowStyles.same(value) === WindowStyles.same(DEFAULTS[key])))
            out[key] = value
    })

    return out
}

// Which of the colours turn: { borderangle: { on, speed, curve, style }, ... }.
function cleanTurning(raw) {
    var all = WindowAnimations.cleanEntries(raw, [])
    var out = {}

    TURNING.forEach(function (leaf) {
        if (has(all, leaf))
            out[leaf] = all[leaf]
    })

    return out
}

function parse(text) {
    var data = null

    try {
        data = JSON.parse(String(text || "{}"))
    } catch (e) {
        data = null
    }
    if (data === null || typeof data !== "object" || Array.isArray(data))
        data = {}

    var own = data.own ? HyprGlass.clean(data.own) : null

    return { on: data.on === true, battery: data.battery === true, builtin: data.builtin === true, look: cleanLook(data.look), turning: cleanTurning(data.turning),
        pane: HyprGlass.clean(data.pane), own: own !== null && HyprGlass.isOwn(own) ? own : null }
}

function serialize(state) {
    var out = {}

    if (state.on) out.on = true
    if (state.battery) out.battery = true
    if (state.builtin) out.builtin = true
    if (Object.keys(state.look).length > 0) out.look = state.look
    if (Object.keys(state.turning).length > 0) out.turning = state.turning
    if (HyprGlass.stored(state.pane) !== undefined) out.pane = HyprGlass.stored(state.pane)
    if (state.own !== null) out.own = HyprGlass.stored(state.own)

    return JSON.stringify(out)
}

function withFlag(text, flag, value) {
    var state = parse(text)

    state[flag] = value === true
    return serialize(state)
}

// `undefined` is the default again. An invalid value leaves the text as it is.
function withValue(text, key, value) {
    var state = parse(text)

    if (!settable(key) || value !== undefined && WindowOptions.clean(WindowOptions.option(key), value) === undefined)
        return serialize(state)

    if (value === undefined)
        delete state.look[key]
    else
        state.look[key] = value
    state.look = cleanLook(state.look)

    return serialize(state)
}

function withTurning(text, turning) {
    var state = parse(text)

    state.turning = cleanTurning(turning)
    return serialize(state)
}

// The defaults again for a list of options, and of colours that turn.
function without(text, keys, leaves) {
    var state = parse(text)

    keys.forEach(function (key) { delete state.look[key] })
    ;(leaves || []).forEach(function (leaf) { delete state.turning[leaf] })
    return serialize(state)
}

// A ready-made glass put on.
function withLook(text, id) {
    var look = LOOKS.filter(function (l) { return l.id === id })[0]
    var state = parse(text)

    if (!look)
        return serialize(state)

    GLASS.forEach(function (key) { delete state.look[key] })
    Object.keys(look.values).forEach(function (key) { state.look[key] = look.values[key] })
    state.look = cleanLook(state.look)

    return serialize(state)
}

// ---- the glass of HyprGlass

function withPane(text, pane) {
    var state = parse(text)

    state.pane = HyprGlass.clean(pane)
    return serialize(state)
}

function withPaneValue(text, key, value, dark) {
    return withPane(text, HyprGlass.withValue(parse(text).pane, key, value, dark))
}

function withoutPane(text, keys) {
    return withPane(text, HyprGlass.without(parse(text).pane, keys))
}

// One of its presets put on, or "own": the person's from before. One of the
// person's is kept, to come back to.
function withPreset(text, id) {
    var state = parse(text)
    var next = id === "own" ? state.own : HyprGlass.preset(id) !== null ? HyprGlass.clean({ preset: id }) : null

    if (next === null)
        return serialize(state)

    if (HyprGlass.isOwn(state.pane))
        state.own = state.pane
    state.pane = next

    return serialize(state)
}

// The preset that is on, or "own".
function currentPreset(state) {
    return HyprGlass.isOwn(state.pane) ? "own" : state.pane.preset
}

// The whole look: the defaults with what was changed over them.
function lookOf(state) {
    var out = {}

    Object.keys(DEFAULTS).forEach(function (key) { out[key] = DEFAULTS[key] })
    Object.keys(state.look).forEach(function (key) { out[key] = state.look[key] })

    return out
}

// The whole look with a ready-made glass in it, for its picture.
function lookWith(state, id) {
    return lookOf(parse(withLook(serialize(state), id)))
}

// The id of the ready-made glass there is now, or "".
function currentLook(state) {
    function glassOf(look) {
        var out = {}

        GLASS.forEach(function (key) {
            if (has(look, key))
                out[key] = look[key]
        })
        return WindowStyles.same(out)
    }

    var now = glassOf(state.look)
    var found = LOOKS.filter(function (l) { return glassOf(cleanLook(l.values)) === now })[0]

    return found ? found.id : ""
}

// How many of these were changed here.
function changed(state, keys, leaves) {
    return keys.filter(function (key) { return has(state.look, key) }).length + (leaves || []).filter(function (leaf) { return has(state.turning, leaf) }).length
}

// ---------------------------------------------------------------------------
// What is sent to Hyprland

// An app that is not to be glass is solid, also where it draws itself see-through.
function solid(rule) {
    if (!rule.set || rule.set.noGlass !== true)
        return rule

    var next = copy(rule)

    delete next.set.noGlass
    delete next.set.opacityUnfocused
    delete next.set.opacityFullscreen
    next.set.opacity = 100
    next.set.opacityExact = true
    next.set.opaque = true
    next.set.noAlpha = true

    return next
}

// What HyprGlass leaves to Hyprland: gaps, corners, borders, shadow, how
// see-through windows are, and a plain blur for the title bars. The same options
// as without it, so that going from one to the other needs no reload.
function lookBeside(state) {
    var look = lookOf(state)
    var out = {}

    Object.keys(look).forEach(function (key) {
        out[key] = has(FIXED_PLUGIN, key) ? FIXED_PLUGIN[key] : OPACITY.indexOf(key) < 0 && GLASS.indexOf(key) >= 0 ? DEFAULTS[key] : look[key]
    })

    if (look.windowShadow === false)
        Object.keys(NO_SHADOW).forEach(function (key) { out[key] = NO_SHADOW[key] })

    return out
}

// The person's options as they are sent: untouched while Liquid glass is off,
// with its look in the place of Window Look while it is on.
function laid(values, state, plugin) {
    if (!state.on)
        return values

    var out = {}
    var look = plugin === true ? lookBeside(state) : lookOf(state)

    Object.keys(values || {}).forEach(function (key) {
        if (KEYS.indexOf(key) < 0)
            out[key] = values[key]
    })
    Object.keys(look).forEach(function (key) { out[key] = look[key] })

    var moving = {}

    Object.keys(out.animations || {}).forEach(function (leaf) {
        if (TURNING.indexOf(leaf) < 0)
            moving[leaf] = out.animations[leaf]
    })
    Object.keys(state.turning).forEach(function (leaf) { moving[leaf] = state.turning[leaf] })
    if (Object.keys(moving).length > 0)
        out.animations = moving
    else
        delete out.animations

    if (out.windowRules)
        out.windowRules = out.windowRules.map(solid)

    return out
}

// What HyprGlass is told: its glass, and the apps that get none (`rules` are the
// person's own). It would draw under a solid window too, and all for nothing.
function pluginLua(state, rules, dark, context) {
    var apart = []

    WindowRules.cleanRules("window", rules).forEach(function (rule, i) {
        var match = rule.off || rule.set.noGlass !== true ? [] : WindowRules.matchLua("window", WindowRules.matchOf(rule))

        // One for each of these rules, with its number: InputSettings.needsReload
        // sees when one goes, as `solid` is in it too.
        if (match.length > 0)
            apart.push("hl.window_rule({ name = \"dynoshell-solid-" + (i + 1) + "\", match = { " + match.join(", ") + " }, tag = \"+" + HyprGlass.TAG_OFF + "\" })")
    })

    return HyprGlass.lua(state.pane, dark, context, apart)
}

// While the glass rests, windows are solid and what blur is left is the plain
// one. (Blur itself stays: the Island's glass may still want it, and has a
// switch of its own.) In the words of WindowModes.js.
var REST = { "decoration.active_opacity": 1, "decoration.inactive_opacity": 1, "decoration.fullscreen_opacity": 1, "decoration.blur.variant": 0 }

// A mode (Gaming, Power saver) has turned blur off.
function noBlur(modes) {
    return (modes || {})["decoration.blur.enabled"] === false
}

// What lies over the options for now: the modes, and the rest of the glass
// with them. One layer for both, so one way back.
function overrides(state, resting, modes, plugin) {
    var out = {}

    Object.keys(modes || {}).forEach(function (name) { out[name] = modes[name] })
    if (state.on && (resting || noBlur(modes))) {
        Object.keys(REST).forEach(function (name) { out[name] = REST[name] })
        if (plugin === true)
            out["plugin.hyprglass.enabled"] = false
    } else if (state.on && plugin === true && out["decoration.shadow.enabled"] === false) {
        // HyprGlass goes on, and needs one.
        delete out["decoration.shadow.enabled"]
        Object.keys(FAINT).forEach(function (name) { out[name] = FAINT[name] })
    }

    return out
}

// ---------------------------------------------------------------------------
// Apps that stay solid. They are App Rules (WindowRules.js), kept there only.

var APP_CHOICES = [{ value: "glass", label: "Liquid glass" }, { value: "solid", label: "Solid" }]

function appChoice(rules, app) {
    var at = WindowRules.appRule(rules || [], app)

    return at >= 0 && rules[at].set.noGlass === true ? "solid" : "glass"
}

function solidApps(rules) {
    return (rules || []).filter(function (rule) {
        return !rule.off && rule.set.noGlass === true && Object.keys(rule.match).length === 1 && has(rule.match, "app")
    }).map(function (rule) { return rule.match.app })
}

// The rules with this app solid or glass, beside what its rule says already.
// A rule with nothing left in it goes.
function withApp(rules, app, choice) {
    var next = copy(rules || [])
    var at = WindowRules.appRule(next, app)

    if (at < 0) {
        if (choice !== "solid")
            return next
        next.push({ match: { app: WindowRules.namesOf(app).join("|") }, set: {} })
        at = next.length - 1
    }

    if (choice === "solid")
        next[at].set.noGlass = true
    else
        delete next[at].set.noGlass

    next[at] = WindowRules.cleanRule("window", next[at])
    if (Object.keys(next[at].set).length === 0)
        next.splice(at, 1)

    return next
}
