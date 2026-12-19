.pragma library

// Pure helpers for the Do Not Disturb schedule. Times are "HH:MM" (24 h).
// Unit-tested with Node (tests/unit/dnd-schedule.test.cjs).

// "22:30" -> 1350 (minutes after midnight); -1 when not a valid time.
function parseTime(text) {
    var match = /^\s*([0-9]{1,2}):([0-9]{2})\s*$/.exec(String(text || ""))

    if (!match)
        return -1

    var hours = Number(match[1])
    var minutes = Number(match[2])

    if (hours > 23 || minutes > 59)
        return -1

    return hours * 60 + minutes
}

// 1350 -> "22:30"; "" when not a minute of the day.
function formatTime(minutes) {
    if (typeof minutes !== "number" || !isFinite(minutes) || minutes < 0 || minutes >= 24 * 60 || Math.floor(minutes) !== minutes)
        return ""

    var hours = Math.floor(minutes / 60)
    var rest = minutes % 60

    return (hours < 10 ? "0" : "") + hours + ":" + (rest < 10 ? "0" : "") + rest
}

// What the settings file stores for a typed time: "7:00" -> "07:00".
// "" when the text is not a valid time.
function normalizeTime(text) {
    return formatTime(parseTime(text))
}

function minutesOfDay(date) {
    return date.getHours() * 60 + date.getMinutes()
}

// True while `now` (minutes of day) is inside [start, end).
// A window that ends before it starts crosses midnight (22:00-07:00).
// Equal or invalid bounds never match, so a half-filled form does nothing.
function isActive(now, start, end) {
    if (start < 0 || end < 0 || start === end)
        return false

    if (start < end)
        return now >= start && now < end

    return now >= start || now < end
}
