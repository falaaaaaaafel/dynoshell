.pragma library

// Keyboard shortcuts for shell actions. A shortcut is stored as text such as
// "SUPER+SHIFT+space" and turned into Hyprland bindings that call the shell's
// IPC (`qs ipc call ...`). Everything here is pure and unit-tested.

// Fixed command table: user text never becomes part of a command, only a
// validated shortcut does.
var ACTIONS = [
    { id: "spotlight", label: "Spotlight", ipc: ["island", "toggle", "spotlight"], suggested: "SUPER+space" },
    { id: "control-centre", label: "Control Centre", ipc: ["island", "toggle", "control-centre"], suggested: "SUPER+C" },
    { id: "dashboard", label: "System dashboard", ipc: ["island", "toggle", "dashboard"], suggested: "SUPER+D" },
    { id: "calendar", label: "Calendar", ipc: ["island", "toggle", "calendar"], suggested: "" },
    { id: "weather", label: "Weather", ipc: ["island", "toggle", "weather"], suggested: "" },
    { id: "power", label: "Power menu", ipc: ["island", "toggle", "power"], suggested: "" },
    { id: "input", label: "Emoji and clipboard", ipc: ["island", "toggle", "input"], suggested: "SUPER+period" },
    { id: "notifications", label: "Notification centre", ipc: ["island", "toggle", "notifications"], suggested: "" },
    { id: "close", label: "Close popups", ipc: ["island", "close"], suggested: "" },
    { id: "settings", label: "Settings", ipc: ["island", "settings"], suggested: "" },
    { id: "dnd", label: "Do Not Disturb", ipc: ["toggles", "dnd"], suggested: "" },
    { id: "caffeine", label: "Caffeine", ipc: ["toggles", "caffeine"], suggested: "" },
    { id: "screenshot", label: "Screenshot", ipc: ["toggles", "screenshot"], suggested: "" },
    { id: "recording", label: "Screen recording", ipc: ["toggles", "recording"], suggested: "" },
    { id: "darkmode", label: "Dark mode", ipc: ["toggles", "darkmode"], suggested: "" },
    { id: "find-cursor", label: "Find my cursor", ipc: ["pointer", "find"], suggested: "" },
    { id: "zoom", label: "Zoom the screen", ipc: ["pointer", "zoom"], suggested: "" },
    // No suggestion: "Use suggested" must never take a key that hyprland.lua
    // may already give to hyprlock (often SUPER+L). The person chooses one in
    // Settings > Lock Screen or Settings > Keyboard.
    { id: "lock", label: "Lock screen", ipc: ["lock", "lock"], suggested: "" }
]

// Example key Settings > Lock Screen shows for the lock action (never bound by itself).
var LOCK_SHORTCUT = "SUPER+L"

var MODIFIERS = ["SUPER", "SHIFT", "CTRL", "ALT"]

var NAMED_KEYS = {
    space: "space", return: "Return", enter: "Return", tab: "Tab", escape: "Escape",
    esc: "Escape", left: "left", right: "right", up: "up", down: "down",
    comma: "comma", period: "period", slash: "slash", grave: "grave",
    minus: "minus", equal: "equal", print: "Print",
    backspace: "BackSpace", delete: "Delete", home: "Home", end: "End",
    pageup: "Prior", pagedown: "Next", prior: "Prior", next: "Next"
}

function actionIds() {
    return ACTIONS.map(function (a) { return a.id })
}

function action(id) {
    for (var i = 0; i < ACTIONS.length; ++i)
        if (ACTIONS[i].id === id)
            return ACTIONS[i]

    return null
}

// Canonical form ("SUPER+SHIFT+space"), or "" when the text is not a valid
// shortcut. Modifiers are ordered SUPER, SHIFT, CTRL, ALT.
function normalizeSpec(text) {
    var parts = String(text || "").split("+").map(function (p) { return p.trim() })

    if (parts.length < 2 || parts.some(function (p) { return p === "" }))
        return ""

    var keyPart = parts[parts.length - 1]
    var mods = parts.slice(0, -1).map(function (m) { return m.toUpperCase() })

    mods = mods.map(function (m) { return m === "WIN" || m === "META" || m === "MOD4" ? "SUPER" : m === "CONTROL" ? "CTRL" : m })

    for (var i = 0; i < mods.length; ++i)
        if (MODIFIERS.indexOf(mods[i]) < 0 || mods.indexOf(mods[i]) !== i)
            return ""

    var lower = keyPart.toLowerCase()
    var key

    if (/^[a-z]$/.test(lower))
        key = lower.toUpperCase()
    else if (/^[0-9]$/.test(lower))
        key = lower
    else if (/^f([1-9]|1[0-2])$/.test(lower))
        key = lower.toUpperCase()
    else if (Object.prototype.hasOwnProperty.call(NAMED_KEYS, lower))
        key = NAMED_KEYS[lower]
    else if (/^XF86[A-Za-z]+$/.test(keyPart))
        key = keyPart
    else
        return ""

    mods.sort(function (a, b) { return MODIFIERS.indexOf(a) - MODIFIERS.indexOf(b) })

    return mods.concat([key]).join("+")
}

// {id: spec} from stored JSON; unknown actions and invalid shortcuts dropped.
function parseBindings(text) {
    var raw

    try {
        raw = JSON.parse(String(text || "{}"))
    } catch (e) {
        return {}
    }

    var out = {}

    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out

    ACTIONS.forEach(function (a) {
        if (Object.prototype.hasOwnProperty.call(raw, a.id)) {
            var spec = normalizeSpec(raw[a.id])
            if (spec !== "")
                out[a.id] = spec
        }
    })

    return out
}

function serialize(bindings) {
    var ordered = {}

    ACTIONS.forEach(function (a) {
        if (bindings[a.id])
            ordered[a.id] = bindings[a.id]
    })

    return JSON.stringify(ordered)
}

// Which other action already uses this shortcut ("" if none).
function conflictWith(bindings, id, spec) {
    for (var other in bindings)
        if (other !== id && bindings[other] === spec)
            return other

    return ""
}

// A shortcut must contain SUPER, CTRL or ALT. SHIFT alone (SHIFT+A) would take
// every capital letter away from all applications. Shortcuts that are already
// stored are not re-checked, so an old settings file stays valid.
function hasCommandModifier(spec) {
    var parts = String(spec).split("+")

    for (var i = 0; i < parts.length - 1; ++i)
        if (parts[i] === "SUPER" || parts[i] === "CTRL" || parts[i] === "ALT")
            return true

    return false
}

// Returns { ok, text, error, conflict }; text is the new stored JSON.
//
// A shortcut that another DynoShell action already uses, or that the person's
// own Hyprland config binds (`options.foreign`, see foreignBinds), is not
// taken silently: the result has ok false and `conflict` says what holds it:
//   { kind: "action", spec, id: <other action id>, label }
//   { kind: "hyprland", spec, label: <description of the Hyprland bind or ""> }
// The caller asks the person and calls again with `options.replace` (the other
// action loses its shortcut) or `options.allowForeign` (the Hyprland bind is
// turned off while DynoShell runs).
function setBinding(text, id, input, options) {
    var opts = options || {}

    if (!action(id))
        return { ok: false, text: text, error: "Unknown action.", conflict: null }

    var bindings = parseBindings(text)
    var raw = String(input || "").trim()

    if (raw === "") {
        delete bindings[id]
        return { ok: true, text: serialize(bindings), error: "", conflict: null }
    }

    var spec = normalizeSpec(raw)

    if (spec === "")
        return { ok: false, text: text, error: "Use modifiers and a key, e.g. SUPER+SHIFT+space.", conflict: null }

    if (!hasCommandModifier(spec))
        return { ok: false, text: text, error: "Add SUPER, CTRL or ALT: a shortcut with only SHIFT would block typing capital letters.", conflict: null }

    var clash = conflictWith(bindings, id, spec)

    if (clash !== "" && opts.replace !== true)
        return {
            ok: false,
            text: text,
            error: spec + " is already used by " + action(clash).label + ".",
            conflict: { kind: "action", spec: spec, id: clash, label: action(clash).label }
        }

    // A key this action already has is not a new clash with Hyprland.
    var foreign = opts.foreign || {}

    if (bindings[id] !== spec
        && Object.prototype.hasOwnProperty.call(foreign, spec)
        && clash === ""
        && opts.allowForeign !== true) {
        var owner = String(foreign[spec] || "")

        return {
            ok: false,
            text: text,
            error: spec + " is used by your Hyprland config" + (owner !== "" ? " (" + owner + ")" : "") + ".",
            conflict: { kind: "hyprland", spec: spec, label: owner }
        }
    }

    if (clash !== "")
        delete bindings[clash]

    bindings[id] = spec

    return { ok: true, text: serialize(bindings), error: "", conflict: null }
}

// The question Settings asks when a shortcut is taken (conflict from setBinding).
function conflictQuestion(conflict, id) {
    var me = action(id)

    if (!conflict || !me)
        return ""

    if (conflict.kind === "action")
        return conflict.spec + " is already used by " + conflict.label + ". Move it to "
            + me.label + "? " + conflict.label + " will then have no shortcut."

    return conflict.spec + " is used by your Hyprland config"
        + (conflict.label ? " (" + conflict.label + ")" : "")
        + ". Use it for " + me.label
        + " anyway? Your Hyprland shortcut stops working while DynoShell uses these keys."
}

// "Use suggested": sets the suggested shortcut of every action that has one and
// leaves every other action as it was (it used to replace everything, which
// silently deleted shortcuts the user had set for actions without a suggestion).
// A suggestion whose keys another kept action already uses, or that the
// person's own Hyprland config binds (`foreign`, see foreignBinds), is skipped.
// Returns { text, skipped: [action labels] }.
function applySuggested(text, foreign) {
    var taken = foreign || {}
    var current = parseBindings(text)
    var result = {}
    var skipped = []

    ACTIONS.forEach(function (a) {
        if (!a.suggested && current[a.id])
            result[a.id] = current[a.id]
    })

    ACTIONS.forEach(function (a) {
        if (!a.suggested)
            return

        var foreignClash =
            current[a.id] !== a.suggested
            && Object.prototype.hasOwnProperty.call(taken, a.suggested)

        if (foreignClash || conflictWith(result, a.id, a.suggested) !== "") {
            skipped.push(a.label)

            if (current[a.id] && conflictWith(result, a.id, current[a.id]) === "")
                result[a.id] = current[a.id]

            return
        }

        result[a.id] = a.suggested
    })

    return { text: serialize(result), skipped: skipped }
}

function suggested() {
    var out = {}

    ACTIONS.forEach(function (a) { if (a.suggested) out[a.id] = a.suggested })

    return serialize(out)
}

// =================================
// SHELL COMMAND (which Quickshell instance receives the IPC call)
// =================================

// Single-quotes an argument for `sh -c` unless it is plainly safe.
function shellQuote(arg) {
    var text = String(arg)

    if (/^[A-Za-z0-9_@%+=:,.\/-]+$/.test(text))
        return text

    return "'" + text.replace(/'/g, "'\\''") + "'"
}

// `qs` selector for THIS shell: an installed config (<config>/quickshell/<name>)
// is addressed by name, anything else by path, so a shortcut never reaches a
// different Quickshell config that happens to be called "default".
function ipcPrefix(shellQmlPath, configHome) {
    var dir = String(shellQmlPath || "").replace(/\/shell\.qml$/, "").replace(/\/+$/, "")
    var home = String(configHome || "").replace(/\/+$/, "")
    var slash = dir.lastIndexOf("/")

    if (home !== "" && slash > 0 && dir.slice(0, slash) === home + "/quickshell")
        return ["qs", "-c", dir.slice(slash + 1)]

    return ["qs", "-p", dir]
}

// Full command line, quoted for the shell that Hyprland's exec_cmd uses.
function ipcCommandLine(id, prefix) {
    var a = action(id)

    if (!a)
        return ""

    return (prefix || ["qs"]).concat(["ipc", "call"], a.ipc).map(shellQuote).join(" ")
}

// =================================
// HYPRLAND (Lua config, 0.55+)
// =================================

// A Lua double-quoted string literal.
function luaString(text) {
    return '"' + String(text).replace(/[\\"\n\r\0-\x1f\x7f]/g, function (c) {
        if (c === "\\") return "\\\\"
        if (c === '"') return '\\"'
        if (c === "\n") return "\\n"
        if (c === "\r") return "\\r"

        return "\\" + ("00" + c.charCodeAt(0)).slice(-3)
    }) + '"'
}

// "SUPER+SHIFT+space" -> "SUPER + SHIFT + space". Hyprland compares the key
// text exactly when unbinding, and both calls use this same text.
function luaKeys(spec) {
    return spec.split("+").join(" + ")
}

// Every bind DynoShell makes carries this description, so the shell can tell
// its own binds from the person's in `hyprctl -j binds` (Hyprland only keeps
// an opaque reference to a Lua dispatcher, so the command cannot be read back).
var DESCRIPTION_PREFIX = "DynoShell: "

function bindLua(id, spec, prefix) {
    var command = ipcCommandLine(id, prefix)

    return command === ""
        ? ""
        : "hl.bind(" + luaString(luaKeys(spec)) + ", hl.dsp.exec_cmd(" + luaString(command)
          + "), { description = " + luaString(DESCRIPTION_PREFIX + action(id).label) + " })"
}

function unbindLua(spec) {
    return "hl.unbind(" + luaString(luaKeys(spec)) + ")"
}

// Content of keybinds.lua, loaded from hyprland.lua.
function confText(bindings, prefix) {
    var lines = [
        "-- Generated by DynoShell (Settings > Keyboard). Do not edit by hand.",
        "-- Load it from hyprland.lua:  dofile(\"<this file>\")"
    ]

    ACTIONS.forEach(function (a) {
        if (bindings[a.id])
            lines.push(bindLua(a.id, bindings[a.id], prefix))
    })

    return lines.join("\n") + "\n"
}

// hyprctl calls that bring a running Hyprland from `previous` to `next`.
// `hyprctl eval` runs Lua; `hyprctl keyword` does not work with a Lua config.
function evalCommand(lua) {
    return ["hyprctl", "eval", lua]
}

// All unbinds come first: hl.unbind removes every earlier bind of that key,
// so with shortcuts swapped between actions an unbind after a bind would
// remove the bind just made. The NEW key is unbound too before it is bound:
// the shell can learn its shortcuts after Hyprland already loaded them from
// keybinds.lua, and a second bind of the same key would fire the action twice
// (a toggle then opens and closes at once). Each key is unbound once.
function liveCommands(previous, next, prefix) {
    var unbinds = []
    var binds = []
    var unbound = {}

    function unbind(spec) {
        if (spec === "" || unbound[spec])
            return

        unbound[spec] = true
        unbinds.push(evalCommand(unbindLua(spec)))
    }

    ACTIONS.forEach(function (a) {
        var before = previous[a.id] || ""
        var after = next[a.id] || ""

        if (before === after)
            return

        unbind(before)
        unbind(after)

        if (after !== "")
            binds.push(evalCommand(bindLua(a.id, after, prefix)))
    })

    return unbinds.concat(binds)
}

// Everything at once (shell start, after a Hyprland reload): each shortcut is
// unbound before it is bound, so a bind that is already there is not doubled.
function startupCommands(bindings, prefix) {
    var commands = []

    ACTIONS.forEach(function (a) {
        if (!bindings[a.id])
            return

        commands.push(evalCommand(unbindLua(bindings[a.id])))
        commands.push(evalCommand(bindLua(a.id, bindings[a.id], prefix)))
    })

    return commands
}

// A full re-apply when the state of Hyprland is unknown (after a failed call or
// a reload): `touched` is every shortcut this shell has bound in this session.
// Those that are no longer wanted are unbound first, then everything wanted is
// unbound and bound again.
function resyncCommands(touched, bindings, prefix) {
    var wanted = {}
    var commands = []

    ACTIONS.forEach(function (a) {
        if (bindings[a.id])
            wanted[bindings[a.id]] = true
    })

    Object.keys(touched || {}).sort().forEach(function (spec) {
        if (!wanted[spec])
            commands.push(evalCommand(unbindLua(spec)))
    })

    return commands.concat(startupCommands(bindings, prefix))
}

// Every shortcut in `bindings`, as a { spec: true } set.
function specSet(bindings) {
    var out = {}

    ACTIONS.forEach(function (a) {
        if (bindings[a.id])
            out[bindings[a.id]] = true
    })

    return out
}

// hyprctl prints "ok" on success. A failed eval can still exit 0, so the
// output decides.
function evalSucceeded(exitCode, output) {
    return exitCode === 0 && /^\s*ok\s*$/i.test(String(output || ""))
}

// =================================
// SHORTCUT CAPTURE (Hyprland shortcuts paused while a field listens)
// =================================

// While a shortcut field listens, Hyprland is put into this submap. It has
// only one bind (Escape leaves it), so no Hyprland shortcut fires and every
// other key reaches the Settings window: SUPER+Q no longer closes the window,
// SUPER+L no longer locks the screen while the person presses it.
var CAPTURE_SUBMAP = "dynoshell-capture"

// Hyprland leaves the submap on its own after this long, even if the shell
// stopped without leaving it.
var CAPTURE_SAFETY_MS = 30000

// Lua for `hyprctl eval` that enters the capture submap. `define` adds the
// submap (needed once per Hyprland config load: entering a submap without any
// bind fails). A token in a Lua global lets the safety timer leave the submap
// only when no later capture started and none was ended.
function captureBeginLua(define) {
    var parts = [
        "DYNOSHELL_CAPTURE = (DYNOSHELL_CAPTURE or 0) + 1",
        "local token = DYNOSHELL_CAPTURE"
    ]

    if (define)
        parts.push(
            "hl.define_submap(" + luaString(CAPTURE_SUBMAP) + ", function() "
            + "hl.bind(\"Escape\", hl.dsp.submap(\"reset\"), { description = "
            + luaString(DESCRIPTION_PREFIX + "leave shortcut capture") + " }) end)"
        )

    parts.push("hl.dispatch(hl.dsp.submap(" + luaString(CAPTURE_SUBMAP) + "))")
    parts.push(
        "if hl.timer then hl.timer(function() if DYNOSHELL_CAPTURE == token then "
        + "hl.dispatch(hl.dsp.submap(\"reset\")) end end, { timeout = "
        + CAPTURE_SAFETY_MS + ", type = \"oneshot\" }) end"
    )

    return parts.join("\n")
}

// Leaves the capture submap (and disarms the safety timer of the last begin).
function captureEndLua() {
    return [
        "DYNOSHELL_CAPTURE = (DYNOSHELL_CAPTURE or 0) + 1",
        "hl.dispatch(hl.dsp.submap(\"reset\"))"
    ].join("\n")
}

// Hyprland modifier mask bits (src/input/Keys.hpp, HL_MODIFIER_*).
var HYPR_MODS = { SHIFT: 1, CTRL: 4, ALT: 8, SUPER: 64 }

// Modifier bits a shortcut cannot hold (Caps Lock, Num Lock, Mod3, Mod5).
var HYPR_OTHER_MODS = 2 | 16 | 32 | 128

// "SUPER+SHIFT+Q" from a modmask and key text, or "" when the bind cannot be
// written as a shortcut (no key text, a keycode bind, other modifiers).
function specFromHypr(modmask, key) {
    var mask = Number(modmask) || 0

    if ((mask & HYPR_OTHER_MODS) !== 0)
        return ""

    var mods = []

    MODIFIERS.forEach(function (m) {
        if (mask & HYPR_MODS[m])
            mods.push(m)
    })

    var keyText = String(key || "").trim()

    if (mods.length === 0 || keyText === "" || keyText.indexOf("+") >= 0)
        return ""

    return normalizeSpec(mods.concat([keyText]).join("+"))
}

// The person's own Hyprland shortcuts, from `hyprctl -j binds`, as
// { spec: label }. Left out: DynoShell's binds (by description, and any key
// DynoShell binds itself: it unbinds that key anyway), mouse and catch-all
// binds, and binds of other submaps (they do not fire in the normal mode).
// The label is the bind's description, or its dispatcher when Hyprland can
// name it, or "".
function foreignBinds(jsonText, ownBindings) {
    var list

    try {
        list = JSON.parse(String(jsonText || ""))
    } catch (e) {
        return {}
    }

    var out = {}

    if (!Array.isArray(list))
        return out

    var own = specSet(ownBindings || {})

    list.forEach(function (b) {
        if (!b || typeof b !== "object" || b.mouse === true || b.catch_all === true)
            return

        if (String(b.submap || "") !== "" && b.submap_universal !== true)
            return

        var description = String(b.description || "")

        if (description.indexOf(DESCRIPTION_PREFIX.trim()) === 0)
            return

        var spec = specFromHypr(b.modmask, b.key)

        if (spec === "" || own[spec] || Object.prototype.hasOwnProperty.call(out, spec))
            return

        var dispatcher = String(b.dispatcher || "")
        var label = description

        if (label === "" && dispatcher !== "" && !/^function\b/.test(dispatcher))
            label = dispatcher + (b.arg ? " " + String(b.arg) : "")

        out[spec] = label.length > 60 ? label.slice(0, 57) + "..." : label
    })

    return out
}

// Keyboard layouts: the layout list as a Lua snippet and as a config file.
// `variants` (optional) is kb_variant ("" clears every variant, so a variant
// removed in Settings does not stay behind).
function layoutLua(layouts, variants) {
    var variantPart = variants === undefined ? "" : ", kb_variant = " + luaString(variants)
    return "hl.config({ input = { kb_layout = " + luaString(layouts) + variantPart + " } })"
}

function layoutFileText(layouts, variants) {
    return [
        "-- Generated by DynoShell (keyboard layout picker). Do not edit by hand.",
        "-- Load it from hyprland.lua:  dofile(\"<this file>\")",
        layoutLua(layouts, variants)
    ].join("\n") + "\n"
}

// Qt key codes -> shortcut text, for the "press a shortcut" field.
var QT_MODS = { SHIFT: 0x02000000, CTRL: 0x04000000, ALT: 0x08000000, META: 0x10000000 }

var QT_NAMED = {
    0x20: "space", 0x01000004: "Return", 0x01000005: "Return", 0x01000001: "Tab", 0x01000002: "Tab",
    0x01000012: "left", 0x01000013: "up", 0x01000014: "right", 0x01000015: "down",
    0x2c: "comma", 0x2e: "period", 0x2f: "slash", 0x60: "grave", 0x2d: "minus",
    0x3d: "equal", 0x01000009: "Print", 0x01000000: "Escape", 0x01000003: "BackSpace",
    0x01000007: "Delete", 0x01000010: "Home", 0x01000011: "End",
    0x01000016: "Prior", 0x01000017: "Next"
}

// With SHIFT held Qt reports the symbol (SHIFT+1 arrives as "!"), but Hyprland
// binds the key itself (SHIFT, 1). These are the US-layout pairs; the shortcut
// can always be typed instead on another layout.
var QT_SHIFTED = {
    0x21: "1", 0x40: "2", 0x23: "3", 0x24: "4", 0x25: "5", 0x5e: "6", 0x26: "7", 0x2a: "8", 0x28: "9", 0x29: "0",
    0x7e: "grave", 0x5f: "minus", 0x2b: "equal", 0x3c: "comma", 0x3e: "period", 0x3f: "slash"
}

// Returns "" for a lone modifier or an unsupported key.
function specFromQtKey(key, modifiers) {
    var name = ""

    if (key >= 0x41 && key <= 0x5a)
        name = String.fromCharCode(key)
    else if (key >= 0x30 && key <= 0x39)
        name = String.fromCharCode(key)
    else if (key >= 0x01000030 && key <= 0x0100003b)
        name = "F" + (key - 0x01000030 + 1)
    else if (Object.prototype.hasOwnProperty.call(QT_NAMED, key))
        name = QT_NAMED[key]
    else if ((modifiers & QT_MODS.SHIFT) && Object.prototype.hasOwnProperty.call(QT_SHIFTED, key))
        name = QT_SHIFTED[key]

    if (name === "")
        return ""

    var mods = []

    if (modifiers & QT_MODS.META) mods.push("SUPER")
    if (modifiers & QT_MODS.SHIFT) mods.push("SHIFT")
    if (modifiers & QT_MODS.CTRL) mods.push("CTRL")
    if (modifiers & QT_MODS.ALT) mods.push("ALT")

    if (mods.length === 0)
        return ""

    return normalizeSpec(mods.concat([name]).join("+"))
}

// ---------------------------------------------------------------------------
// Shortcut cheat sheet (Settings > Keyboard > Shortcuts, R53)

// Every shortcut in one list: DynoShell's own (`bindings`, { actionId: spec })
// and the person's own Hyprland ones (`foreign`, { spec: label }), as
// [{ spec, mods: ["SUPER", ...], key, label, source: "dynoshell" | "hyprland" }],
// sorted by modifiers, then key. A spec DynoShell binds is listed once, as DynoShell's.
function cheatSheet(bindings, foreign) {
    var out = []
    var seen = {}
    var own = bindings || {}
    var theirs = foreign || {}

    ACTIONS.forEach(function (a) {
        var spec = normalizeSpec(own[a.id] || "")
        if (spec === "" || seen[spec])
            return
        seen[spec] = true
        out.push(cheatEntry(spec, a.label, "dynoshell"))
    })

    Object.keys(theirs).forEach(function (raw) {
        var spec = normalizeSpec(raw)
        if (spec === "" || seen[spec])
            return
        seen[spec] = true
        out.push(cheatEntry(spec, String(theirs[raw] || "") || "Hyprland shortcut", "hyprland"))
    })

    out.sort(function (a, b) {
        var ma = a.mods.join("+")
        var mb = b.mods.join("+")
        if (a.mods.length !== b.mods.length)
            return a.mods.length - b.mods.length
        if (ma !== mb)
            return ma < mb ? -1 : 1
        return a.key.toLowerCase() < b.key.toLowerCase() ? -1 : a.key.toLowerCase() > b.key.toLowerCase() ? 1 : 0
    })

    return out
}

function cheatEntry(spec, label, source) {
    var parts = spec.split("+")
    return { spec: spec, mods: parts.slice(0, -1), key: parts[parts.length - 1], label: label, source: source }
}

// The entries that use every modifier held now (an empty list holds none: all).
function cheatFilter(list, held) {
    var want = Array.isArray(held) ? held : []
    if (want.length === 0)
        return list
    return list.filter(function (e) {
        return want.every(function (m) { return e.mods.indexOf(m) >= 0 })
    })
}

// Qt modifier flags -> ["SUPER", "SHIFT", "CTRL", "ALT"] (in that order).
function modsFromQt(modifiers) {
    var m = Number(modifiers) || 0
    var out = []
    if (m & 0x10000000) out.push("SUPER")
    if (m & 0x02000000) out.push("SHIFT")
    if (m & 0x04000000) out.push("CTRL")
    if (m & 0x08000000) out.push("ALT")
    return out
}
