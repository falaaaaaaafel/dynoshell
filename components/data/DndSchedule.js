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
