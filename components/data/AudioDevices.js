.pragma library

// Pure helpers for Settings > Sound & Display: output and input devices, the
// microphone level and the volume of each app that plays sound. They read what
// `pactl --format=json ...` prints (PulseAudio 16+ or PipeWire's pipewire-pulse)
// and build the `pactl` commands that change it. No I/O; unit-tested with Node
// (tests/unit/audio-devices.test.cjs).
//
// Field names were read from PulseAudio's src/utils/pactl.c: `info` has
// default_sink_name / default_source_name; sinks and sources have index, name,
// description, mute, volume { <channel>: { value_percent: "50%" } },
// monitor_source (a source that only mirrors a sink names that sink) and
// properties; a sink input has index, sink, corked, mute, volume, properties
// (application.name, application.icon_name, media.name ...).

// Highest volume offered (PulseAudio allows boosting past 100 %).
var MAXIMUM_PERCENT = 150

var SUBSCRIBE_COMMAND = ["pactl", "subscribe"]

function parseJson(text) {
    try {
        var value = JSON.parse(String(text === undefined || text === null ? "" : text))
        return value
    } catch (error) {
        return null
    }
}

// The loudest channel's percentage, as pavucontrol shows it; -1 if unknown.
function volumePercent(volume) {
    if (!volume || typeof volume !== "object")
        return -1

    var best = -1

    for (var key in volume) {
        var channel = volume[key]
        var text = channel && channel.value_percent !== undefined ? String(channel.value_percent) : ""
        var match = /^(\d+)%$/.exec(text.trim())

        if (match)
            best = Math.max(best, parseInt(match[1], 10))
    }

    return best
}

function property(object, key) {
    var props = object && object.properties
    var value = props && typeof props === "object" ? props[key] : undefined

    return value === undefined || value === null ? "" : String(value)
}

function text(value) {
    return value === undefined || value === null ? "" : String(value)
}

// { defaultSink, defaultSource } from `pactl --format=json info`.
function parseInfo(jsonText) {
    var info = parseJson(jsonText)

    if (!info || typeof info !== "object" || Array.isArray(info))
        return { defaultSink: "", defaultSource: "" }

    return {
        defaultSink: text(info.default_sink_name),
        defaultSource: text(info.default_source_name)
    }
}

// A source that only mirrors an output ("Monitor of ...") is not a microphone.
function isMonitorSource(source) {
    var monitorOf = text(source && source.monitor_source)

    if (monitorOf !== "" && monitorOf !== "n/a")
        return true

    if (property(source, "device.class") === "monitor")
        return true

    return /\.monitor$/.test(text(source && source.name))
}

// Devices from `pactl --format=json list sinks` (or `sources`):
// [{ index, name, label, volume, muted, isDefault, icon }], monitors left out,
// the default first and the rest by label.
function parseDevices(jsonText, defaultName, kind) {
    var list = parseJson(jsonText)

    if (!Array.isArray(list))
        return []

    var devices = []

    for (var i = 0; i < list.length; ++i) {
        var item = list[i]

        if (!item || typeof item !== "object" || text(item.name) === "")
            continue

        if (kind === "source" && isMonitorSource(item))
            continue

        var name = text(item.name)

        devices.push({
            index: Number(item.index),
            name: name,
            label: text(item.description) || property(item, "device.description") || name,
            volume: volumePercent(item.volume),
            muted: item.mute === true,
            isDefault: name === String(defaultName || ""),
            icon: deviceIcon(item, kind)
        })
    }

    devices.sort(function (a, b) {
        if (a.isDefault !== b.isDefault)
            return a.isDefault ? -1 : 1

        return a.label.localeCompare(b.label)
    })

    return devices
}

// A Settings icon name for a device: headphones / headset for those, a
// microphone for inputs, speakers otherwise.
function deviceIcon(device, kind) {
    var hint = (property(device, "device.form_factor") + " " + property(device, "device.icon_name")
                + " " + text(device && device.active_port)).toLowerCase()

    if (/head(phone|set)|earbud|hands-?free|bluez/.test(hint))
        return "headphones"

    return kind === "source" ? "mic" : "sound"
}

// Apps playing sound, from `pactl --format=json list sink-inputs`:
// [{ index, label, detail, volume, muted, paused, icon }]. Event sounds
// (media.role "event", a click or a notification) are left out.
function parseStreams(jsonText) {
    var list = parseJson(jsonText)

    if (!Array.isArray(list))
        return []

    var streams = []

    for (var i = 0; i < list.length; ++i) {
        var item = list[i]

        if (!item || typeof item !== "object" || !isFinite(Number(item.index)))
            continue

        if (property(item, "media.role") === "event")
            continue

        var app = property(item, "application.name")
            || property(item, "application.process.binary")
            || property(item, "node.name")
            || "Unknown app"
        var media = property(item, "media.name")

        streams.push({
            index: Number(item.index),
            label: app,
            detail: media !== "" && media !== app ? media : "",
            volume: volumePercent(item.volume),
            muted: item.mute === true,
            paused: item.corked === true,
            iconName: property(item, "application.icon_name")
        })
    }

    streams.sort(function (a, b) {
        var byLabel = a.label.localeCompare(b.label)
        return byLabel !== 0 ? byLabel : a.index - b.index
    })

    return streams
}

// One line of `pactl subscribe` that changes what the Sound page shows.
function isDeviceEvent(line) {
    return /^Event '(new|change|remove)' on (sink|source|sink-input|server|card) #\d+/.test(String(line).trim())
}

function clampPercent(value) {
    var number = Math.round(Number(value))

    if (!isFinite(number))
        return -1

    return Math.max(0, Math.min(MAXIMUM_PERCENT, number))
}

// A device name as pactl reports it; anything that could be read as an
// option, or holds spaces or control characters, is refused.
function safeName(name) {
    var value = text(name)

    return /^[A-Za-z0-9_][A-Za-z0-9_.:@+-]*$/.test(value) ? value : ""
}

function safeIndex(index) {
    var number = Number(index)

    return Number.isInteger(number) && number >= 0 ? String(number) : ""
}

// Commands; [] when the input is not usable.
function setDefaultCommand(kind, name) {
    var value = safeName(name)

    if (value === "" || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-default-" + kind, value]
}

function setDeviceVolumeCommand(kind, name, percent) {
    var value = safeName(name)
    var level = clampPercent(percent)

    if (value === "" || level < 0 || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-" + kind + "-volume", value, level + "%"]
}

function setDeviceMuteCommand(kind, name, muted) {
    var value = safeName(name)

    if (value === "" || (kind !== "sink" && kind !== "source"))
        return []

    return ["pactl", "set-" + kind + "-mute", value, muted ? "1" : "0"]
}

function setStreamVolumeCommand(index, percent) {
    var value = safeIndex(index)
    var level = clampPercent(percent)

    if (value === "" || level < 0)
        return []

    return ["pactl", "set-sink-input-volume", value, level + "%"]
}

function setStreamMuteCommand(index, muted) {
    var value = safeIndex(index)

    if (value === "")
        return []

    return ["pactl", "set-sink-input-mute", value, muted ? "1" : "0"]
}

// The device to show as chosen: the default, or the first one.
function chosen(devices) {
    if (!devices || devices.length === 0)
        return null

    for (var i = 0; i < devices.length; ++i) {
        if (devices[i].isDefault)
            return devices[i]
    }

    return devices[0]
}
