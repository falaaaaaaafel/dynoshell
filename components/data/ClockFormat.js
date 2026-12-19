.pragma library

// The format string of every clock (idle Island, pill module, calendar) is
// built here from one preference, so they always agree. Pure and unit-tested.
//
//   "." -> "HH.mm"  (12.15)
//   ":" -> "HH:mm"  (12:15)

var SEPARATORS = [".", ":"]
var DEFAULT_SEPARATOR = "."

// Anything that is not an allowed separator falls back to the default.
function normalizeSeparator(value) {
    return SEPARATORS.indexOf(value) >= 0 ? value : DEFAULT_SEPARATOR
}

// Qt date format for hours and minutes (24-hour clock).
function timeFormat(separator) {
    return "HH" + normalizeSeparator(separator) + "mm"
}

// What the clock reads at 12:15, for the Settings choice labels.
function example(separator) {
    return "12" + normalizeSeparator(separator) + "15"
}
