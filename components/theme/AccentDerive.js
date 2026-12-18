.pragma library

.import "../data/ColorExtract.js" as ColorExtract
.import "ColorMath.js" as ColorMath

// ========================================
// ACCENT DERIVATION
// ========================================
//
// While a track is playing the system accent follows the colour of its cover.
// The six accent tokens of a palette (primary, its container, the selected
// container and the text on each) are derived from that one colour and blended
// into the theme's own tokens by `strength`, so the accent glides in and out and
// returns to exactly the chosen theme at strength 0.
//
// The cover colour is already readable on the popup surface
// (MediaAccentExtractor); every text-on-X pair is checked for contrast here.

var ACCENT_KEYS = [
    "primary",
    "textOnPrimary",
    "primaryContainer",
    "textOnPrimaryContainer",
    "selectedContainer",
    "textOnSelectedContainer"
]

var MINIMUM_CONTRAST = 4.5

var WHITE = { r: 255, g: 255, b: 255 }
var BLACK = { r: 0, g: 0, b: 0 }
var INK = "#101114"

// Black ink or white, whichever reads better on `background` (rgb).
function textOn(background) {
    var ink = ColorExtract.hexToRgb(INK)

    return ColorExtract.contrast(WHITE, background) >= ColorExtract.contrast(ink, background)
        ? "#FFFFFF"
        : INK
}

function readableText(tone, backgroundRgb, mode) {
    return ColorExtract.readableOn(
        tone,
        ColorExtract.rgbToHex(backgroundRgb),
        MINIMUM_CONTRAST
    ).toUpperCase()
}

// The accent tokens for a cover colour, or null for an unusable colour.
function family(mode, mediaHex) {
    var media = ColorExtract.hexToRgb(mediaHex)

    if (!media)
        return null

    var dark = mode !== "light"
    var mix = ColorExtract.mixRgb

    var container = dark ? mix(BLACK, media, 0.38) : mix(WHITE, media, 0.20)
    var selected = dark ? mix(BLACK, media, 0.30) : mix(WHITE, media, 0.26)
    var tone = dark ? mix(WHITE, media, 0.15) : mix(BLACK, media, 0.30)

    return {
        primary: ColorExtract.rgbToHex(media).toUpperCase(),
        textOnPrimary: textOn(media),
        primaryContainer: ColorExtract.rgbToHex(container).toUpperCase(),
        textOnPrimaryContainer: readableText(tone, container, mode),
        selectedContainer: ColorExtract.rgbToHex(selected).toUpperCase(),
        textOnSelectedContainer: readableText(tone, selected, mode)
    }
}

// A copy of `palette` with its accent tokens moved towards the cover colour by
// `strength` (0 = unchanged, 1 = fully the cover colour). Never changes `palette`.
function apply(palette, mode, mediaHex, strength) {
    var k = Number(strength)

    if (!(k > 0.0005))
        return palette

    var derived = family(mode, mediaHex)

    if (!derived)
        return palette

    k = Math.min(1, k)

    var result = {}

    for (var key in palette)
        result[key] = palette[key]

    for (var i = 0; i < ACCENT_KEYS.length; ++i) {
        var name = ACCENT_KEYS[i]

        result[name] = ColorMath.blend(palette[name], derived[name], k)
    }

    return result
}
