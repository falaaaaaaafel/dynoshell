.pragma library

// Pure helpers for the workspace indicator in the pill module and the
// workspace badge (the island turns into a circle with the number when you
// switch). No I/O; unit-tested with Node (tests/unit/workspaces.test.cjs).

// What a workspace shows: its number, or the first letters of a named one.
function label(id, name) {
    var text = String(name === undefined || name === null ? "" : name).trim()
    var number = Number(id)

    if (/^-?\d+$/.test(text)) return text
    if (text === "" && isFinite(number)) return String(Math.round(number))
    return text.slice(0, 2)
}

// entries: [{ id, name, windows }] from Hyprland; focusedId: the focused one.
// Only normal workspaces (id > 0, not special ones) that hold at least one
// window are shown, sorted by number; the focused one is marked active. An
// empty workspace is left out even when it is the focused one.
function visibleWorkspaces(entries, focusedId) {
    var list = Array.isArray(entries) ? entries : []

    return list
        .filter(function (w) {
            return w && Number(w.id) > 0 && Number(w.windows) > 0
        })
        .sort(function (a, b) { return Number(a.id) - Number(b.id) })
        .map(function (w) {
            return { id: Number(w.id), label: label(w.id, w.name), active: Number(w.id) === Number(focusedId) }
        })
}

// The indicator is shown only when it has two or more workspaces to show.
function shouldShow(items) {
    return Array.isArray(items) && items.length >= 2
}

// The badge is shown for a switch between two normal workspaces, not for the
// first reading at start and not for special workspaces (scratchpads).
function badgeFor(previousId, nextId, nextName) {
    var before = Number(previousId)
    var after = Number(nextId)

    if (!isFinite(before) || !isFinite(after) || before === after || after <= 0)
        return ""

    return label(nextId, nextName)
}
