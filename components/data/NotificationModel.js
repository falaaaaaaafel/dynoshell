.pragma library

// Pure helpers for the notification centre: normalising what `makoctl list -j`
// returns, grouping history by application, per-application mute lists and
// action buttons. No I/O; unit-tested with Node (tests/unit/notification-model.test.cjs).

function appKey(name) {
    return String(name || "").trim().toLowerCase()
}

function appLabel(item) {
    var name = String(item && item.app_name || "").trim()
    return name.length > 0 ? name : "Application"
}

// Mako lists actions as an object { key: label }; other tools use an array of
// { key, label } or [key, label]. Anything else yields no actions. The
// implicit "default" action (a click on the body) is not shown as a button.
function normalizeActions(raw) {
    var actions = []

    if (Array.isArray(raw)) {
        for (var i = 0; i < raw.length; ++i) {
            var entry = raw[i]

            if (Array.isArray(entry) && entry.length >= 2)
                actions.push({ key: String(entry[0]), label: String(entry[1]) })
            else if (entry && typeof entry === "object" && entry.key !== undefined)
                actions.push({ key: String(entry.key), label: String(entry.label !== undefined ? entry.label : entry.key) })
        }
    } else if (raw && typeof raw === "object") {
        for (var key in raw)
            actions.push({ key: String(key), label: String(raw[key]) })
    }

    return actions.filter(function (action) {
        return action.key !== "default" && action.label.length > 0
    })
}

function normalize(item) {
    var copy = {}

    for (var field in item)
        copy[field] = item[field]

    copy.app = appLabel(item)
    copy.actions = normalizeActions(item && item.actions)

    return copy
}

// Newest first (higher id = newer), grouped so that every application's
// notifications are adjacent, with the application that notified most
// recently on top.
function arrange(list) {
    var items = (Array.isArray(list) ? list : [])
        .filter(function (item) { return item && item.id !== undefined })
        .map(normalize)

    items.sort(function (a, b) { return Number(b.id) - Number(a.id) })

    var order = []
    // Null prototype: an application called "constructor" is only a name.
    var groups = Object.create(null)

    items.forEach(function (item) {
        var key = appKey(item.app)

        if (!groups[key]) {
            groups[key] = []
            order.push(key)
        }

        groups[key].push(item)
    })

    var result = []

    order.forEach(function (key) {
        groups[key].forEach(function (item) {
            item.groupCount = groups[key].length
            result.push(item)
        })
    })

    return result
}

// =================================
// MUTE LIST (stored as a JSON array string in the preferences)
// =================================

function parseMuted(text) {
    try {
        var parsed = JSON.parse(String(text || "[]"))

        if (!Array.isArray(parsed))
            return []

        return parsed
            .map(function (name) { return String(name).trim() })
            .filter(function (name) { return name.length > 0 })
    } catch (error) {
        return []
    }
}

function isMuted(text, app) {
    var key = appKey(app)

    return key.length > 0 && parseMuted(text).some(function (name) {
        return appKey(name) === key
    })
}

// Returns the new stored string with `app` muted or un-muted.
function toggleMuted(text, app) {
    var key = appKey(app)
    var list = parseMuted(text)

    if (key.length === 0)
        return JSON.stringify(list)

    var present = list.some(function (name) { return appKey(name) === key })

    list = present
        ? list.filter(function (name) { return appKey(name) !== key })
        : list.concat([String(app).trim()])

    return JSON.stringify(list)
}

// `makoctl invoke -n <id> <action>`; a numeric id and a plain key (never starting with "-") are accepted.
function invokeCommand(id, key) {
    var number = Number(id)

    if (!isFinite(number) || number < 0 || Math.floor(number) !== number)
        return null

    var action = String(key || "")

    if (!/^[A-Za-z0-9._:][A-Za-z0-9._:-]*$/.test(action))
        return null

    return ["makoctl", "invoke", "-n", String(number), action]
}

// Mako mode that hides the daemon's own banners while DynoShell draws them.
var BANNER_MODE = "dynoshell"

function suppressCommand(enable) {
    return ["makoctl", "mode", enable ? "-a" : "-r", BANNER_MODE]
}

// Mako reports urgency as 0/1/2 or as a word, depending on the version.
function isCritical(item) {
    var urgency = item ? item.urgency : undefined

    return Number(urgency) === 2 || String(urgency || "").toLowerCase() === "critical"
}

// Which new notifications may raise a banner. Muted applications never do.
// While Do Not Disturb is on only critical ones do (they are meant to break
// through); everything still reaches the history.
function bannerCandidates(items, mutedText, dnd) {
    return (Array.isArray(items) ? items : []).filter(function (item) {
        if (isMuted(mutedText, item.app))
            return false

        return !dnd || isCritical(item)
    })
}
