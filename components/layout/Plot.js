.pragma library

// ========================================
// PLOT: GEOMETRY FOR SMALL GRAPHICS
// ========================================
//
// Rings, gauges, clock hands and axis ticks, by trigonometry. Angles are in
// degrees, 0 at twelve o'clock and growing clockwise (as a clock and a gauge
// read); screen y grows downwards.

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value))
}

// The point at `angle` on a circle of radius r around (cx, cy).
function polar(cx, cy, r, angle) {
    var rad = (angle - 90) * Math.PI / 180
    return { x: cx + r * Math.cos(rad), y: cy + r * Math.sin(rad) }
}

// Qt's arcs (PathAngleArc, Canvas arc) count from three o'clock; ours from
// twelve. Both grow clockwise on screen.
function qtAngle(angle) {
    return angle - 90
}

// The sweep of a gauge that fills `fraction` of `span` degrees.
function sweep(fraction, span) {
    return clamp(Number(fraction) || 0, 0, 1) * (span === undefined ? 360 : span)
}

// Where a gauge of `span` degrees starts so it is symmetric about the bottom
// (span 270 starts at 225, i.e. seven-thirty).
function gaugeStart(span) {
    return 180 + (360 - span) / 2
}

// Length of an arc: r * angle in radians.
function arcLength(r, angle) {
    return r * Math.abs(angle) * Math.PI / 180
}

// A round cap adds half the stroke at each end; the visible gap that keeps
// two capped segments `gap` px apart is gap + stroke, in degrees at radius r.
function capGapDegrees(r, stroke, gap) {
    return (gap + stroke) / Math.max(1, r) * 180 / Math.PI
}

// Hands of an analog clock at hours:minutes:seconds, in degrees.
function clockHands(hours, minutes, seconds) {
    var s = seconds || 0
    var m = (minutes || 0) + s / 60
    var h = (hours % 12) + m / 60
    return { hour: h * 30, minute: m * 6, second: s * 6 }
}

// "Nice" axis ticks (Heckbert, Graphics Gems 1990): a step of 1, 2 or 5 times
// a power of ten, about `count` ticks covering [low, high].
function niceNumber(x, round) {
    var exponent = Math.floor(Math.log(x) / Math.LN10)
    var fraction = x / Math.pow(10, exponent)
    var nice
    if (round)
        nice = fraction < 1.5 ? 1 : fraction < 3 ? 2 : fraction < 7 ? 5 : 10
    else
        nice = fraction <= 1 ? 1 : fraction <= 2 ? 2 : fraction <= 5 ? 5 : 10
    return nice * Math.pow(10, exponent)
}

function niceTicks(low, high, count) {
    if (!(high > low))
        return { min: low, max: low, step: 0, ticks: [low] }
    var range = niceNumber(high - low, false)
    var step = niceNumber(range / Math.max(1, (count || 5) - 1), true)
    var min = Math.floor(low / step) * step
    var max = Math.ceil(high / step) * step
    var ticks = []
    for (var v = min; v <= max + step / 2; v += step)
        ticks.push(Math.round(v / step) * step)
    return { min: min, max: max, step: step, ticks: ticks }
}

// y of `value` on a chart of `height` px showing [min, max] (top = max).
function scaleY(value, min, max, height) {
    if (max === min)
        return height / 2
    return height - (clamp(value, min, max) - min) / (max - min) * height
}

// `count` points in the unit square spread evenly without a grid: x steps by
// the golden ratio's fractional part (the most irrational step, so no two
// points line up), y by equal rows (a Kronecker / Fibonacci lattice).
var PHI_FRACTION = (Math.sqrt(5) - 1) / 2

function goldenSpots(count) {
    var spots = []
    var n = Math.max(0, Math.floor(count))
    for (var i = 0; i < n; i++) {
        var x = (0.5 + (i + 1) * PHI_FRACTION) % 1
        spots.push({ x: x, y: (i + 0.5) / n })
    }
    return spots
}
