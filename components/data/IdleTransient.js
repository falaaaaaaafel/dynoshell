.pragma library

// Decisions for the live idle states: the level HUD (short-lived: volume or
// brightness changed) and the mini media player (lasts while a track exists).
// Pure and unit-tested; the manager only feeds it readings.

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

// A player has a track (playing or paused) when it reports a title.
function mediaPresent(title) {
    return String(title || "").trim() !== ""
}

// The media player stays on the idle surface for as long as a track exists.
// Hovering the idle surface shows the clock and date instead.
function visibleMode(mode, hovered) {
    return mode === "media" && hovered ? "" : mode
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
