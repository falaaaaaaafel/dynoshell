.pragma library

// Wallpaper drawn by DynoShell (Settings > Wallpaper): which picture each
// screen shows, how it is fitted, the folder of pictures (listed with one
// `find`), the slideshow order, and other wallpaper programs that would draw
// at the same time.

var EXTENSIONS = ["jpg", "jpeg", "png", "webp", "bmp", "gif"]

var FILLS = ["fill", "fit", "stretch", "center", "tile"]

var FILL_OPTIONS = [
    { value: "fill", label: "Fill the screen (crop)" },
    { value: "fit", label: "Fit inside (bars)" },
    { value: "stretch", label: "Stretch" },
    { value: "center", label: "Centre, actual size" },
    { value: "tile", label: "Tile" }
]

var SLIDESHOW_OPTIONS = [
    { value: "0", label: "Never" },
    { value: "5", label: "Every 5 minutes" },
    { value: "15", label: "Every 15 minutes" },
    { value: "30", label: "Every 30 minutes" },
    { value: "60", label: "Every hour" },
    { value: "180", label: "Every 3 hours" },
    { value: "1440", label: "Every day" }
]

// Programs that draw a wallpaper too (process names).
var OTHER_TOOLS = ["swww-daemon", "awww-daemon", "hyprpaper", "swaybg", "mpvpaper", "wpaperd"]

function isImage(path) {
    var m = /\.([A-Za-z0-9]+)$/.exec(String(path || ""))
    return m !== null && EXTENSIONS.indexOf(m[1].toLowerCase()) >= 0
}

// An absolute path without control characters; "~/" becomes the home folder.
function expandHome(path, home) {
    var p = String(path || "").trim()

    if (p === "~" || p.indexOf("~/") === 0)
        p = String(home || "") + p.slice(1)

    return cleanPath(p)
}

function cleanPath(path) {
    var p = String(path || "")

    if (p.charAt(0) !== "/" || /[\u0000-\u001f]/.test(p) || p.length > 1024)
        return ""

    return p.length > 1 ? p.replace(/\/+$/, "") : p
}

// A path as a file URL an Image can load (# and ? would cut it short).
function fileUrl(path) {
    var p = cleanPath(path)

    if (p === "")
        return ""

    return "file://" + p.split("/").map(encodeURIComponent).join("/")
}

function fileName(path) {
    var p = String(path || "")
    return p.slice(p.lastIndexOf("/") + 1)
}

// What `find` printed (one path per line) -> the pictures, by name.
function parseList(output) {
    var seen = {}
    var out = []
    var lines = String(output || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        var p = cleanPath(lines[i])

        if (p !== "" && isImage(p) && !seen[p]) {
            seen[p] = true
            out.push(p)
        }
    }

    out.sort(function (a, b) { return fileName(a).toLowerCase().localeCompare(fileName(b).toLowerCase()) || a.localeCompare(b) })
    return out
}

// Lists the pictures directly in `folder` (not in folders inside it).
function listCommand(folder) {
    var f = cleanPath(folder)

    if (f === "")
        return []

    var names = []
    for (var i = 0; i < EXTENSIONS.length; ++i) {
        if (i > 0)
            names.push("-o")
        names.push("-iname", "*." + EXTENSIONS[i])
    }

    return ["find", f + "/", "-maxdepth", "1", "-type", "f", "("].concat(names).concat([")"])
}

// The slideshow's next picture after `current` (the first when unknown).
function nextPath(list, current) {
    if (!list || list.length === 0)
        return ""

    var i = list.indexOf(current)
    return list[(i + 1) % list.length]
}

function safeScreen(name) {
    return typeof name === "string" && /^[A-Za-z0-9][A-Za-z0-9._-]{0,47}$/.test(name)
}

// The stored per-screen pictures -> { screen: path }; bad entries are dropped.
function parsePerScreen(text) {
    var raw

    try {
        raw = JSON.parse(String(text || ""))
    } catch (e) {
        return {}
    }

    var out = {}

    if (!raw || typeof raw !== "object" || Array.isArray(raw))
        return out

    for (var key in raw) {
        var p = cleanPath(raw[key])
        if (safeScreen(key) && p !== "")
            out[key] = p
    }

    return out
}

// `map` with `screen` set to `path` ("" removes it), as sorted JSON text.
function withScreen(map, screen, path) {
    var next = parsePerScreen(JSON.stringify(map || {}))

    if (!safeScreen(screen))
        return serialize(next)

    var p = cleanPath(path)

    if (p === "")
        delete next[screen]
    else
        next[screen] = p

    return serialize(next)
}

function serialize(map) {
    var keys = Object.keys(map || {}).sort()
    var out = {}

    for (var i = 0; i < keys.length; ++i)
        out[keys[i]] = map[keys[i]]

    return JSON.stringify(out)
}

// The picture a screen shows: its own one, else the slideshow's, else the
// common one.
function pathFor(screen, perScreen, slideshowPath, path) {
    if (perScreen && perScreen[screen])
        return perScreen[screen]

    return slideshowPath || path || ""
}

// How an Image draws: Qt's fill mode name and whether it is decoded at the
// screen's size (fill, fit and stretch need no more pixels than the screen
// has; centre and tile show the picture at its own size).
function fill(mode) {
    switch (mode) {
    case "fit": return { fillMode: "PreserveAspectFit", screenSized: true }
    case "stretch": return { fillMode: "Stretch", screenSized: true }
    case "center": return { fillMode: "Pad", screenSized: false }
    case "tile": return { fillMode: "Tile", screenSized: false }
    default: return { fillMode: "PreserveAspectCrop", screenSized: true }
    }
}

// `pgrep -l -x 'a|b'` prints "1234 name" lines -> the names, once each.
function parseRunning(output) {
    var out = []
    var lines = String(output || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        var m = /^\s*\d+\s+(\S+)\s*$/.exec(lines[i])

        if (m && OTHER_TOOLS.indexOf(m[1]) >= 0 && out.indexOf(m[1]) < 0)
            out.push(m[1])
    }

    return out
}

var RUNNING_COMMAND = ["pgrep", "-l", "-x", OTHER_TOOLS.join("|")]

function stopCommand(name) {
    return OTHER_TOOLS.indexOf(name) >= 0 ? ["pkill", "-x", name] : []
}
