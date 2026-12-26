.pragma library

// Settings > About > DynoShell: who makes DynoShell, the project's badges and
// what is new in this version. Pure data and pure functions, unit-tested.
// Only public project facts live here: the GitHub name and project links.

var DEVELOPER = {
    name: "falaaaaaaafel",
    role: "Developer",
    url: "https://github.com/falaaaaaaafel"
}

var PROJECT = {
    url: "https://github.com/falaaaaaaafel/dynoshell",
    releasesUrl: "https://github.com/falaaaaaaafel/dynoshell/releases",
    checksUrl: "https://github.com/falaaaaaaafel/dynoshell/actions/workflows/ci.yml",
    license: "GPL-3.0-or-later",
    licenseUrl: "https://github.com/falaaaaaaafel/dynoshell/blob/main/LICENSE"
}

// The README's badges, drawn by the page itself (no picture is fetched).
// tone names a colour the page draws; url, when set, opens on click.
function badges(version) {
    var v = String(version === undefined || version === null ? "" : version).trim()

    return [
        { id: "ci", label: "CI", value: "GitHub Actions", tone: "green", url: PROJECT.checksUrl },
        { id: "license", label: "License", value: "GPL v3+", tone: "blue", url: PROJECT.licenseUrl },
        { id: "version", label: "Version", value: v !== "" ? v : "unknown", tone: "green", url: PROJECT.releasesUrl },
        { id: "status", label: "Status", value: "stable", tone: "green", url: "" },
        { id: "hyprland", label: "Hyprland", value: "0.55+ (Lua config)", tone: "cyan", url: "" },
        { id: "quickshell", label: "Quickshell", value: "0.3.x", tone: "purple", url: "" },
        { id: "qt", label: "Qt", value: "6.12", tone: "green", url: "" }
    ]
}

// Shown under "What's new" for this version: short, plain lines.
var WHATS_NEW_VERSION = "1.6.1"

var WHATS_NEW = [
    { icon: "keyboard", title: "The clipboard history pastes", text: "Pick an item or an emoji and it goes into the window you were in, also in a terminal. Hold Shift to only copy." },
    { icon: "backup", title: "Copy it again and again", text: "The second time used to empty the clipboard, and the row under the pointer did not light up. Both are fixed." },
    { icon: "wallpaper", title: "Files, folders and pictures", text: "Copied files are in the history with their name and place, and pictures show what they are." },
    { icon: "controlcentre", title: "You choose", text: "Settings > Control Centre > Paste right away turns the pasting off." },
    { icon: "power", title: "The battery on the Island", text: "Since 1.6.0: a ring right of the clock, and a right click on the Island opens everything about power." }
]

// Whether the page may open a link: only https links to the project's own
// GitHub pages, with nothing a shell or a browser could read as more.
function isOpenable(url) {
    if (typeof url !== "string" || url.length === 0 || url.length > 200)
        return false

    if (!/^[A-Za-z0-9:\/._\-]+$/.test(url))
        return false

    if (url.indexOf("..") !== -1)
        return false

    return url === DEVELOPER.url
        || url.indexOf(DEVELOPER.url + "/") === 0
}
