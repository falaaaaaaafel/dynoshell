.pragma library

// Decisions for the short-lived idle states: the level HUD (volume or
// brightness changed) and the mini media display (track changed). Pure and
// unit-tested; the manager only feeds it readings.

function clampPercent(value) {
    var n = Number(value)

    if (!isFinite(n))
        return 0

    return Math.max(0, Math.min(100, Math.round(n)))
}

// Which level moved between two readings: "volume", "brightness" or "".
// A reading only counts as a baseline once its tool has answered
// (`*Available`), so starting the shell, or a tool appearing late, is silent.
function levelChange(prev, next) {
    if (!prev || !next)
        return ""

    if (prev.volumeAvailable && next.volumeAvailable
        && (prev.volume !== next.volume || prev.muted !== next.muted))
        return "volume"

    if (prev.brightnessAvailable && next.brightnessAvailable
        && prev.brightness !== next.brightness)
        return "brightness"

    return ""
}

// What the HUD draws for a kind.
function describeLevel(kind, reading) {
    if (kind === "volume") {
        var muted = reading.muted === true
        var percent = clampPercent(reading.volume)

        return {
            kind: "volume",
            percent: muted ? 0 : percent,
            icon: muted || percent === 0 ? "volume-muted" : "volume",
            label: muted ? "Muted" : percent + "%"
        }
    }

    var level = clampPercent(reading.brightness)

    return { kind: "brightness", percent: level, icon: "brightness", label: level + "%" }
}

// Identity of what is playing; empty when nothing is.
function mediaKey(title, artist) {
    var t = String(title || "").trim()

    if (t === "")
        return ""

    return t + "\u0001" + String(artist || "").trim()
}

// Show the mini display when a new track starts or playback begins.
// `previous` is { key, playing } from the last reading (null at start).
function mediaStarted(previous, key, playing) {
    if (!previous || key === "" || !playing)
        return false

    return key !== previous.key || !previous.playing
}

// HUD has priority over the media display.
function pickMode(hudActive, mediaActive) {
    return hudActive ? "hud" : mediaActive ? "media" : ""
}

// Width/height of the idle surface for a mode, from the settings numbers.
function surfaceSize(mode, sizes) {
    if (mode === "hud")
        return { width: sizes.hudWidth, height: sizes.pillHeight }

    if (mode === "media")
        return { width: sizes.mediaWidth, height: sizes.mediaHeight }

    return null
}
