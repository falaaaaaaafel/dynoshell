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
var WHATS_NEW_VERSION = "1.2.0"

var WHATS_NEW = [
    { icon: "datetime", title: "24 ringtones", text: "Long ringtones in six moods for alarms, the timer and reminders. Alarms now ring First Light." },
    { icon: "apps", title: "30 sound packs", text: "24 new packs in six families: mallets, keys, chimes, strings, airy and digital." },
    { icon: "notifications", title: "60 alert sounds", text: "Single sounds for any event, from chimes to soft and digital. Settings > Ringtones > Alerts." },
    { icon: "appearance", title: "Lists like a phone", text: "Grouped lists with a play button, a tick and a search field." },
    { icon: "sound", title: "Made for DynoShell", text: "Every sound is original, in stereo with a little room echo." }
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
