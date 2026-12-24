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
var WHATS_NEW_VERSION = "1.3.0"

var WHATS_NEW = [
    { icon: "island", title: "A new shape for the Island", text: "Smooth corners like a phone's icons, or a notch at the top edge. Round is still there. Settings > Island & Popups > Shape." },
    { icon: "appearance", title: "Shadows in colour", text: "They follow your theme, are black or white, or take a colour of your own. Settings > Appearance > Shadows." },
    { icon: "windows", title: "Settings is an ordinary window", text: "Move it, resize it, tile it or minimise it. It opens again the way you left it." },
    { icon: "windows", title: "Title bars like macOS", text: "For every app, with a red, a yellow and a green button. Turn them on in Settings > Window Look > Title bar." },
    { icon: "island", title: "Window pill", text: "Left of the Island: the active window, the layout, and minimised windows. A click brings one back." },
    { icon: "palette", title: "Over 230 window options", text: "19 complete styles, every tiling layout, how new windows open, and rules you make by picking an open app. On five pages." },
    { icon: "keyboard", title: "Shortcuts for windows", text: "130 things for keys, mouse buttons and the wheel. None is set until you choose it." },
    { icon: "power", title: "Gaming and Power saver", text: "Window effects go off in fullscreen games or on battery, and come back afterwards." }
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
