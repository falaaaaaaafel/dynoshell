.pragma library

// Ringtones (R63): which sound plays for which event, from which pack, how
// loud, and when DynoShell keeps quiet. Pure logic; SoundManager plays.
//
// A tone is written as a string:
//   ""                    the pack's own sound for the event
//   "pack:<pack>/<sound>" a built-in sound, e.g. "pack:bells/reminder"
//   "file:<absolute path>" a sound file of your own
//   "none"                silent

var PACKS = [
    { id: "glass", name: "Glass", blurb: "Clear and sparkling, like a tapped glass." },
    { id: "wood", name: "Wood", blurb: "A soft marimba: warm and round." },
    { id: "bubbles", name: "Bubbles", blurb: "Playful rising blips." },
    { id: "bells", name: "Bells", blurb: "Warm chimes with a long ring." },
    { id: "kalimba", name: "Kalimba", blurb: "A plucked thumb piano." },
    { id: "aurora", name: "Aurora", blurb: "Soft, airy chords." }
]

// Every pack has each of these, made by scripts/make-tones.py.
var SOUNDS = [
    { id: "notification", name: "Notification" },
    { id: "message", name: "Message" },
    { id: "reminder", name: "Reminder" },
    { id: "alarm", name: "Alarm" },
    { id: "timer", name: "Timer" },
    { id: "done", name: "Done" },
    { id: "charger-on", name: "Plugged in" },
    { id: "charger-off", name: "Unplugged" },
    { id: "battery-low", name: "Battery low" },
    { id: "volume", name: "Tick" },
    { id: "screenshot", name: "Shutter" },
    { id: "lock", name: "Lock" },
    { id: "unlock", name: "Unlock" },
    { id: "device-added", name: "Connected" },
    { id: "device-removed", name: "Disconnected" },
    { id: "click", name: "Tap" },
    { id: "error", name: "Oops" }
]

// group: alerts ring through Do Not Disturb, quiet hours and full screen.
var EVENTS = [
    { id: "notification", group: "notifications", label: "New notification", sound: "notification", on: true },
    { id: "reminder", group: "alerts", label: "Reminder", sound: "reminder", on: true },
    { id: "alarm", group: "alerts", label: "Alarm", sound: "alarm", on: true },
    { id: "timer", group: "alerts", label: "Timer done", sound: "timer", on: true },
    { id: "charger-on", group: "system", label: "Charger plugged in", sound: "charger-on", on: true },
    { id: "charger-off", group: "system", label: "Charger unplugged", sound: "charger-off", on: true },
    { id: "battery-low", group: "system", label: "Battery low", sound: "battery-low", on: true },
    { id: "volume", group: "system", label: "Volume changed", sound: "volume", on: false },
    { id: "screenshot", group: "system", label: "Screenshot taken", sound: "screenshot", on: true },
    { id: "lock", group: "system", label: "Screen locked", sound: "lock", on: true },
    { id: "unlock", group: "system", label: "Screen unlocked", sound: "unlock", on: true },
    { id: "wrong-password", group: "system", label: "Wrong password", sound: "error", on: true },
    { id: "device-added", group: "system", label: "Device connected", sound: "device-added", on: true },
    { id: "device-removed", group: "system", label: "Device removed", sound: "device-removed", on: true },
    { id: "update-ready", group: "system", label: "Update ready", sound: "done", on: true },
    { id: "ui-click", group: "interface", label: "Taps in the interface", sound: "click", on: true }
]

var GROUPS = [
    { id: "alerts", label: "Alarms, timers and reminders" },
    { id: "notifications", label: "Notifications" },
    { id: "system", label: "System" },
    { id: "interface", label: "Interface" }
]

var AUDIO_FILE = /\.(ogg|oga|opus|wav|flac|mp3)$/i

function packIds() { return PACKS.map(function (p) { return p.id }) }
function soundIds() { return SOUNDS.map(function (s) { return s.id }) }

function pack(id) {
    for (var i = 0; i < PACKS.length; i++)
        if (PACKS[i].id === id) return PACKS[i]
    return null
}

function sound(id) {
    for (var i = 0; i < SOUNDS.length; i++)
        if (SOUNDS[i].id === id) return SOUNDS[i]
    return null
}

function event(id) {
    for (var i = 0; i < EVENTS.length; i++)
        if (EVENTS[i].id === id) return EVENTS[i]
    return null
}

function validPack(id) { return pack(id) ? id : "glass" }

function isAlert(eventId) {
    var e = event(eventId)
    return !!e && e.group === "alerts"
}

// ---------------------------------------------------------------- tones

// "" | "none" | "pack:<pack>/<sound>" | "file:/abs/path.ext"; anything else "".
function cleanTone(tone) {
    var t = String(tone === undefined || tone === null ? "" : tone).trim()
    if (t === "" || t === "none")
        return t
    var m = /^pack:([a-z]+)\/([a-z-]+)$/.exec(t)
    if (m)
        return pack(m[1]) && sound(m[2]) ? t : ""
    if (t.indexOf("file:") === 0) {
        var path = t.slice(5)
        if (path.charAt(0) === "/" && path.length < 1024 && AUDIO_FILE.test(path) && path.indexOf("\n") < 0)
            return t
    }
    return ""
}

function packTone(packId, soundId) { return "pack:" + packId + "/" + soundId }

function fileTone(path) { return cleanTone("file:" + String(path || "").trim()) }

// A problem with a file of your own, in words; "" when fine.
function fileProblem(path) {
    var p = String(path || "").trim()
    if (p === "")
        return ""
    if (p.charAt(0) !== "/")
        return "Give the full path, starting with /."
    if (!AUDIO_FILE.test(p))
        return "Use an OGG, Opus, WAV, FLAC or MP3 file."
    return ""
}

// The path of a tone, relative to the sounds folder for built-in ones
// ("glass/notification.ogg") or absolute for your own; "" for none.
function tonePath(tone, packId, eventId, soundsDir) {
    var t = cleanTone(tone)
    if (t === "none")
        return ""
    if (t.indexOf("file:") === 0)
        return t.slice(5)
    var p, s
    if (t === "") {
        var e = event(eventId)
        p = validPack(packId)
        s = e ? e.sound : (sound(eventId) ? eventId : "notification")
    } else {
        var parts = t.slice(5).split("/")
        p = parts[0]
        s = parts[1]
    }
    var dir = String(soundsDir || "")
    return (dir ? dir.replace(/\/+$/, "") + "/" : "") + p + "/" + s + ".ogg"
}

// What to show for a tone: "Glass · Reminder", "my-song.ogg", "Silent".
function toneLabel(tone, packId, eventId) {
    var t = cleanTone(tone)
    if (t === "none")
        return "Silent"
    if (t.indexOf("file:") === 0) {
        var path = t.slice(5)
        return path.slice(path.lastIndexOf("/") + 1)
    }
    if (t === "") {
        var e = event(eventId)
        var s = sound(e ? e.sound : eventId)
        return "Pack sound" + (s ? " (" + s.name + ")" : "")
    }
    var parts = t.slice(5).split("/")
    return pack(parts[0]).name + " · " + sound(parts[1]).name
}

// ---------------------------------------------------------------- per event

function parseJson(text, fallback) {
    try {
        var v = JSON.parse(String(text || ""))
        return v && typeof v === "object" ? v : fallback
    } catch (e) {
        return fallback
    }
}

// {eventId: {on: bool, tone: string}} with defaults filled in, unknown dropped.
function events(text) {
    var raw = parseJson(text, {})
    var out = {}
    EVENTS.forEach(function (e) {
        var r = raw[e.id] && typeof raw[e.id] === "object" ? raw[e.id] : {}
        out[e.id] = {
            on: typeof r.on === "boolean" ? r.on : e.on,
            tone: cleanTone(r.tone)
        }
    })
    return out
}

// Only what differs from the defaults is saved.
function setEvent(text, eventId, patch) {
    if (!event(eventId))
        return String(text || "{}")
    var all = events(text)
    var cur = all[eventId]
    if (patch && typeof patch.on === "boolean") cur.on = patch.on
    if (patch && patch.tone !== undefined) cur.tone = cleanTone(patch.tone)
    var out = {}
    EVENTS.forEach(function (e) {
        var v = all[e.id]
        var item = {}
        if (v.on !== e.on) item.on = v.on
        if (v.tone !== "") item.tone = v.tone
        if (Object.keys(item).length) out[e.id] = item
    })
    return JSON.stringify(out)
}

// ---------------------------------------------------------------- per app

function cleanApp(name) {
    return String(name || "").trim().slice(0, 120)
}

// [{app, tone}] sorted by name; empty names and bad tones dropped.
function appTones(text) {
    var raw = parseJson(text, {})
    var out = []
    Object.keys(raw).forEach(function (k) {
        var app = cleanApp(k)
        var tone = cleanTone(raw[k])
        if (app && tone !== "")
            out.push({ app: app, tone: tone })
    })
    out.sort(function (a, b) { return a.app.toLowerCase() < b.app.toLowerCase() ? -1 : a.app.toLowerCase() > b.app.toLowerCase() ? 1 : 0 })
    return out
}

// tone "" removes the app's own tone.
function setAppTone(text, app, tone) {
    var name = cleanApp(app)
    var map = {}
    appTones(text).forEach(function (a) { map[a.app] = a.tone })
    if (!name)
        return JSON.stringify(map)
    var t = cleanTone(tone)
    if (t === "")
        delete map[name]
    else
        map[name] = t
    return JSON.stringify(map)
}

function appTone(text, app) {
    var name = cleanApp(app).toLowerCase()
    var list = appTones(text)
    for (var i = 0; i < list.length; i++)
        if (list[i].app.toLowerCase() === name) return list[i].tone
    return ""
}

// ---------------------------------------------------------------- quiet

// "HH:MM" -> minutes after midnight, or -1.
function minutes(hhmm) {
    var m = /^([01]?\d|2[0-3]):([0-5]\d)$/.exec(String(hhmm || "").trim())
    return m ? Number(m[1]) * 60 + Number(m[2]) : -1
}

// Quiet hours may cross midnight (22:00-07:00). Equal ends: never quiet.
function inQuietHours(nowMinutes, from, to) {
    var a = minutes(from), b = minutes(to), n = Number(nowMinutes)
    if (a < 0 || b < 0 || a === b || !isFinite(n))
        return false
    return a < b ? (n >= a && n < b) : (n >= a || n < b)
}

function volume(percent) {
    var v = Number(percent)
    if (!isFinite(v)) v = 70
    return Math.max(0, Math.min(100, Math.round(v))) / 100
}

// Should this event make a sound now, and which file?
// ctx: { prefs: {soundsEnabled, soundPack, soundVolume, soundEventsJson,
//        soundAppTonesJson, soundUiClicks, soundQuietHours, soundQuietFrom,
//        soundQuietTo, soundQuietFullscreen, soundDndMutes},
//        app, dnd, fullscreen, nowMinutes, soundsDir, tone (a preview) }
// -> { play, path, volume, reason }
function decide(eventId, ctx) {
    var c = ctx || {}
    var p = c.prefs || {}
    var e = event(eventId)
    var no = function (reason) { return { play: false, path: "", volume: 0, reason: reason } }
    if (!e) return no("unknown event")
    if (p.soundsEnabled === false) return no("sounds are off")
    var ev = events(p.soundEventsJson)[eventId]
    if (!ev.on) return no("this event is off")
    if (eventId === "ui-click" && p.soundUiClicks !== true) return no("interface taps are off")
    if (e.group !== "alerts") {
        if (c.dnd && p.soundDndMutes !== false) return no("Do Not Disturb")
        if (p.soundQuietHours === true && inQuietHours(c.nowMinutes, p.soundQuietFrom, p.soundQuietTo))
            return no("quiet hours")
        if (c.fullscreen && p.soundQuietFullscreen !== false) return no("an app is full screen")
    }
    var tone = ev.tone
    if (eventId === "notification" && c.app) {
        var own = appTone(p.soundAppTonesJson, c.app)
        if (own !== "") tone = own
    }
    var path = tonePath(tone, p.soundPack, eventId, c.soundsDir)
    if (path === "") return no("silent")
    var level = volume(p.soundVolume)
    // Interface taps sit well under everything else.
    if (eventId === "ui-click" || eventId === "volume") level = level * 0.5
    return { play: level > 0, path: path, volume: level, reason: level > 0 ? "" : "volume is 0" }
}

// One line of `udevadm monitor --udev --subsystem-match=usb/usb_device`:
// "UDEV  [123.45] add      /devices/.../usb1/1-2 (usb)" -> the event id.
function usbEvent(line) {
    var m = /^UDEV\s+\[[0-9.]+\]\s+(add|remove)\s+\S+\s+\(usb\)\s*$/.exec(String(line || ""))
    return m ? (m[1] === "add" ? "device-added" : "device-removed") : ""
}

var USB_EVENTS_COMMAND = ["udevadm", "monitor", "--udev", "--subsystem-match=usb/usb_device"]

// An alarm that rings louder and louder: from a fifth of the volume to all
// of it over riseSeconds, smoothly.
function riseVolume(elapsedMs, riseSeconds, target) {
    var t = Number(target)
    if (!isFinite(t)) t = 1
    var rise = Number(riseSeconds)
    if (!isFinite(rise) || rise <= 0) return t
    var k = Math.max(0, Math.min(1, Number(elapsedMs) / (rise * 1000)))
    k = k * k * (3 - 2 * k)
    return t * (0.2 + 0.8 * k)
}
