.pragma library

// Pure helpers for the volume and brightness sliders: parsing the output of
// `wpctl` (PipeWire) and `brightnessctl`, and building the set commands.
// No I/O; unit-tested with Node (tests/unit/system-levels.test.cjs).

// Never let the slider turn the screen fully off.
var MINIMUM_BRIGHTNESS = 5

function clampPercent(value, minimum, maximum) {
    var number = Math.round(Number(value))

    if (!isFinite(number))
        return minimum

    return Math.max(minimum, Math.min(maximum, number))
}

// `wpctl get-volume @DEFAULT_AUDIO_SINK@` -> "Volume: 0.45" or "Volume: 0.45 [MUTED]".
// Returns { percent, muted } or null. Boosted volumes (> 100 %) are capped for display.
function parseVolume(text) {
    var match = /Volume:\s*([0-9]*\.?[0-9]+)/.exec(String(text || ""))

    if (!match)
        return null

    return {
        percent: clampPercent(Number(match[1]) * 100, 0, 100),
        muted: /\[MUTED\]/.test(String(text))
    }
}

// `brightnessctl -m` -> "intel_backlight,backlight,4800,50%,9600".
// Returns the percentage (0-100) of the first device or null.
function parseBrightness(text) {
    var lines = String(text || "").split("\n")

    for (var i = 0; i < lines.length; ++i) {
        var fields = lines[i].trim().split(",")

        if (fields.length < 5)
            continue

        var match = /^([0-9]+)%$/.exec(fields[3])

        if (match)
            return clampPercent(Number(match[1]), 0, 100)
    }

    return null
}

function volumeSetCommand(percent) {
    var level = clampPercent(percent, 0, 100) / 100

    return ["wpctl", "set-volume", "-l", "1.0", "@DEFAULT_AUDIO_SINK@", level.toFixed(2)]
}

function brightnessSetCommand(percent) {
    return ["brightnessctl", "set", clampPercent(percent, MINIMUM_BRIGHTNESS, 100) + "%"]
}
