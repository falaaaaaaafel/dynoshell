.pragma library
.import "Oklch.js" as Oklch

// The Weather popup's sky card (R60): a soft sky gradient in OKLCH that
// follows the weather and day or night, one blurred glow for the sun or moon,
// thin haze bands, and a fine texture for rain, snow and storms. Pure data;
// WeatherSky.qml draws it.

// Open-Meteo WMO code -> one of the sky kinds.
function kind(code) {
    var c = Number(code)
    if (!isFinite(c))
        return "partly"
    if (c === 0)
        return "clear"
    if (c === 1 || c === 2)
        return "partly"
    if (c === 3)
        return "cloudy"
    if (c === 45 || c === 48)
        return "fog"
    if ((c >= 51 && c <= 67) || (c >= 80 && c <= 82))
        return "rain"
    if ((c >= 71 && c <= 77) || c === 85 || c === 86)
        return "snow"
    if (c >= 95 && c <= 99)
        return "storm"
    return "partly"
}

var KINDS = ["clear", "partly", "cloudy", "fog", "rain", "snow", "storm"]

// Sky stops as [lightness, chroma, hue] for top and bottom, day and night.
var SKY = {
    clear:  { day: [[0.56, 0.125, 252], [0.80, 0.075, 228]], night: [[0.17, 0.055, 272], [0.31, 0.070, 258]] },
    partly: { day: [[0.60, 0.095, 248], [0.82, 0.050, 232]], night: [[0.19, 0.045, 268], [0.32, 0.050, 255]] },
    cloudy: { day: [[0.63, 0.030, 245], [0.79, 0.018, 238]], night: [[0.22, 0.020, 260], [0.33, 0.018, 250]] },
    fog:    { day: [[0.73, 0.016, 240], [0.85, 0.010, 228]], night: [[0.27, 0.014, 255], [0.38, 0.012, 245]] },
    rain:   { day: [[0.46, 0.048, 246], [0.63, 0.036, 234]], night: [[0.18, 0.030, 258], [0.29, 0.028, 248]] },
    snow:   { day: [[0.72, 0.040, 238], [0.90, 0.020, 222]], night: [[0.25, 0.035, 255], [0.40, 0.030, 240]] },
    storm:  { day: [[0.30, 0.060, 292], [0.45, 0.050, 272]], night: [[0.15, 0.050, 295], [0.26, 0.045, 278]] }
}

// The glow: the sun (warm), the moon (cool) or a storm's violet light.
// x and y are fractions of the card; size is a fraction of the card width.
function glow(k, day) {
    if (k === "storm")
        return { color: Oklch.fromOklch(0.62, 0.13, 300), x: 0.78, y: 0.32, size: 0.62, alpha: 0.42 }
    if (k === "fog" || k === "rain")
        return { color: Oklch.fromOklch(day ? 0.95 : 0.90, 0.02, day ? 90 : 240), x: 0.80, y: 0.22, size: 0.55, alpha: day ? 0.22 : 0.14 }
    var strength = { clear: 1.0, partly: 0.75, cloudy: 0.32, snow: 0.45 }[k] || 0.5
    return day
        ? { color: Oklch.fromOklch(0.95, 0.11, 82), x: 0.82, y: 0.24, size: 0.50, alpha: 0.62 * strength }
        : { color: Oklch.fromOklch(0.93, 0.03, 240), x: 0.82, y: 0.26, size: 0.36, alpha: 0.38 * strength }
}

// Haze bands: soft horizontal clouds, blurred by the view. y and height are
// fractions of the card height, width of the card width.
function haze(k, day) {
    var white = Oklch.fromOklch(day ? 0.98 : 0.80, 0.01, 240)
    var grey = Oklch.fromOklch(day ? 0.86 : 0.45, 0.012, 250)
    switch (k) {
    case "clear":
        return []
    case "partly":
        return [{ x: 0.40, y: 0.30, w: 0.52, h: 0.20, color: white, alpha: day ? 0.55 : 0.22 },
                { x: 0.18, y: 0.62, w: 0.46, h: 0.16, color: white, alpha: day ? 0.30 : 0.14 }]
    case "cloudy":
        return [{ x: 0.30, y: 0.18, w: 0.75, h: 0.24, color: grey, alpha: 0.55 },
                { x: -0.05, y: 0.50, w: 0.70, h: 0.22, color: white, alpha: day ? 0.40 : 0.16 },
                { x: 0.45, y: 0.70, w: 0.65, h: 0.20, color: grey, alpha: 0.45 }]
    case "fog":
        return [{ x: -0.10, y: 0.38, w: 1.20, h: 0.16, color: white, alpha: day ? 0.55 : 0.22 },
                { x: -0.10, y: 0.62, w: 1.20, h: 0.18, color: white, alpha: day ? 0.65 : 0.26 },
                { x: -0.10, y: 0.84, w: 1.20, h: 0.18, color: white, alpha: day ? 0.70 : 0.30 }]
    case "snow":
        return [{ x: 0.20, y: 0.16, w: 0.80, h: 0.24, color: white, alpha: day ? 0.45 : 0.18 }]
    default: // rain, storm
        return [{ x: 0.10, y: 0.08, w: 0.95, h: 0.26, color: grey, alpha: 0.60 },
                { x: -0.10, y: 0.34, w: 0.70, h: 0.18, color: grey, alpha: 0.40 }]
    }
}

// A small deterministic generator, so the texture is the same every time.
function seeded(seed) {
    var s = (Math.floor(Number(seed) || 1) % 2147483647 + 2147483647) % 2147483647 || 1
    return function () {
        s = (s * 48271) % 2147483647
        return (s - 1) / 2147483646
    }
}

// Fine texture: rain streaks, snow dots, or nothing. Positions are fractions
// of the card; length and size in pixels.
function texture(k, count) {
    var n = Math.max(0, Math.min(120, Math.round(Number(count) || 0)))
    var rnd = seeded(k === "snow" ? 7 : 11)
    var items = []
    if (k === "rain" || k === "storm") {
        for (var i = 0; i < n; ++i)
            items.push({ x: rnd() * 1.1 - 0.05, y: rnd() * 1.0 - 0.1, length: 8 + rnd() * 10,
                         alpha: 0.10 + rnd() * 0.16 })
    } else if (k === "snow") {
        for (var j = 0; j < n; ++j)
            items.push({ x: rnd(), y: rnd(), size: 1.5 + rnd() * 2.5, alpha: 0.35 + rnd() * 0.45 })
    }
    return items
}

// Rain falls with a slight slant (degrees from vertical).
var RAIN_ANGLE = 14

// How dark the left-hand text shade must be so white text stays readable:
// the smallest alpha of black over the sky's top colour that reaches a
// contrast of `minimum` (4.5 by default).
function scrimAlpha(top, minimum) {
    var want = Number(minimum) > 0 ? Number(minimum) : 4.5
    for (var a = 0; a <= 0.9001; a += 0.02) {
        if (Oklch.contrast("#ffffff", Oklch.mix(top, "#000000", a)) >= want)
            return Math.round(a * 100) / 100
    }
    return 0.9
}

// Everything the card draws, for a WMO code and day or night.
function sky(code, isDay) {
    var k = kind(code)
    var day = isDay !== false
    var stops = SKY[k][day ? "day" : "night"]
    var top = Oklch.fromOklch(stops[0][0], stops[0][1], stops[0][2])
    var bottom = Oklch.fromOklch(stops[1][0], stops[1][1], stops[1][2])
    var bands = haze(k, day)
    // The shade must hold where the text is, over the sky and over any haze
    // band at its strongest (its centre).
    var scrim = Math.max(scrimAlpha(top), scrimAlpha(bottom))
    for (var i = 0; i < bands.length; ++i) {
        scrim = Math.max(scrim,
                         scrimAlpha(Oklch.mix(top, bands[i].color, bands[i].alpha)),
                         scrimAlpha(Oklch.mix(bottom, bands[i].color, bands[i].alpha)))
    }
    return {
        kind: k,
        day: day,
        top: top,
        bottom: bottom,
        glow: glow(k, day),
        haze: bands,
        texture: k === "rain" || k === "storm" ? "rain" : (k === "snow" ? "snow" : "none"),
        textureCount: k === "storm" ? 46 : (k === "rain" ? 38 : (k === "snow" ? 44 : 0)),
        scrim: scrim,
        ink: "#ffffff"
    }
}
