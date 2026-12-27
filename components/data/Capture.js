.pragma library
.import "Recording.js" as Recording

// The screenshot and recording bar (Super+Shift+5): what can be captured, the
// options, the geometry of a selection and the commands that save, copy, open,
// trim and delete what was captured.
// Pure; tested in tests/unit/capture.test.cjs.
//
// A rectangle is { x, y, width, height }. A selection is in the logical pixels
// of one screen, counted from that screen's own corner.

// The six buttons, in the order of the bar.
var MODES = [
    { id: "photo-screen", kind: "photo", what: "screen", label: "Capture the whole screen" },
    { id: "photo-window", kind: "photo", what: "window", label: "Capture a window" },
    { id: "photo-area", kind: "photo", what: "area", label: "Capture an area" },
    { id: "video-screen", kind: "video", what: "screen", label: "Record the whole screen" },
    { id: "video-window", kind: "video", what: "window", label: "Record a window" },
    { id: "video-area", kind: "video", what: "area", label: "Record an area" }
]

function mode(id) {
    return MODES.filter(function (m) { return m.id === id })[0] || MODES[2]
}

// ---------------------------------------------------------------------------
// Options

// `note`: what the place means for a recording, which is always a file.
var PLACES = [
    { id: "default", label: "Screenshots and ScreenRecordings" },
    { id: "desktop", label: "Desktop" },
    { id: "documents", label: "Documents" },
    { id: "clipboard", label: "Clipboard only", note: "Recordings are still saved as a file" },
    { id: "other", label: "Other folder" }
]

var TIMERS = [0, 5, 10]

var DEFAULTS = {
    timer: 0,
    place: "default",
    folder: "",
    // A photo never had the pointer in it, a recording always had.
    photoCursor: false,
    videoCursor: true,
    mic: false,
    system: false,
    remember: true,
    thumbnail: true,
    // What was used last: a mode and a selection.
    mode: "photo-area",
    screen: "",
    area: null
}

function isObject(value) {
    return value !== null && typeof value === "object" && !Array.isArray(value)
}

// A folder a person typed: absolute or in the home folder, one line.
function folderOk(text) {
    return typeof text === "string" && text.length <= 1024 && /^(\/|~(\/|$))/.test(text) && !/[\0-\x1f\x7f]/.test(text)
}

function rect(value) {
    if (!isObject(value))
        return null

    var out = { x: Number(value.x), y: Number(value.y), width: Number(value.width), height: Number(value.height) }

    return [out.x, out.y, out.width, out.height].every(isFinite) && out.width >= 1 && out.height >= 1 ? out : null
}

// The stored options; whatever is missing or wrong is as it was at the start.
function parseOptions(text) {
    var raw = {}

    try {
        raw = JSON.parse(String(text || "{}"))
    } catch (e) {
        raw = {}
    }

    if (!isObject(raw))
        raw = {}

    var out = {}

    Object.keys(DEFAULTS).forEach(function (key) {
        out[key] = typeof DEFAULTS[key] === "boolean" && typeof raw[key] === "boolean" ? raw[key] : DEFAULTS[key]
    })

    if (TIMERS.indexOf(raw.timer) >= 0)
        out.timer = raw.timer
    if (folderOk(raw.folder))
        out.folder = raw.folder
    if (PLACES.some(function (p) { return p.id === raw.place }) && (raw.place !== "other" || out.folder !== ""))
        out.place = raw.place
    if (MODES.some(function (m) { return m.id === raw.mode }))
        out.mode = raw.mode
    if (typeof raw.screen === "string" && raw.screen.length <= 64)
        out.screen = raw.screen
    out.area = rect(raw.area)

    return out
}

// The text to store after `changes`.
function withOptions(text, changes) {
    var now = parseOptions(text)

    Object.keys(changes).forEach(function (key) { now[key] = changes[key] })

    return JSON.stringify(parseOptions(JSON.stringify(now)))
}

// ---------------------------------------------------------------------------
// Selection

// A click that shook a little is no selection.
var SMALLEST = 8

function clamp(value, low, high) {
    return Math.max(low, Math.min(high, value))
}

function between(ax, ay, bx, by, bounds) {
    var x1 = clamp(Math.round(Math.min(ax, bx)), 0, bounds.width)
    var y1 = clamp(Math.round(Math.min(ay, by)), 0, bounds.height)
    var x2 = clamp(Math.round(Math.max(ax, bx)), 0, bounds.width)
    var y2 = clamp(Math.round(Math.max(ay, by)), 0, bounds.height)

    return { x: x1, y: y1, width: x2 - x1, height: y2 - y1 }
}

function bigEnough(area) {
    return area !== null && area !== undefined && area.width >= SMALLEST && area.height >= SMALLEST
}

// The same size elsewhere, never over the edge of the screen.
function moved(area, dx, dy, bounds) {
    return {
        x: clamp(Math.round(area.x + dx), 0, Math.max(0, bounds.width - area.width)),
        y: clamp(Math.round(area.y + dy), 0, Math.max(0, bounds.height - area.height)),
        width: area.width,
        height: area.height
    }
}

// `edge`: "left", "top-right", ...: that edge follows the pointer, also past
// the one across from it.
function resized(area, edge, dx, dy, bounds) {
    var left = area.x + (/left/.test(edge) ? dx : 0)
    var right = area.x + area.width + (/right/.test(edge) ? dx : 0)
    var top = area.y + (/top/.test(edge) ? dy : 0)
    var bottom = area.y + area.height + (/bottom/.test(edge) ? dy : 0)
    var out = between(left, top, right, bottom, bounds)

    out.width = Math.max(SMALLEST, out.width)
    out.height = Math.max(SMALLEST, out.height)

    return moved(out, 0, 0, bounds)
}

// What is under the pointer: "left", "top-left", ..., "inside" or "".
function partAt(area, x, y, reach) {
    if (!bigEnough(area) || x < area.x - reach || y < area.y - reach
            || x > area.x + area.width + reach || y > area.y + area.height + reach)
        return ""

    // Of a small selection the middle stays free, to move it.
    var insideX = Math.min(reach, area.width / 4)
    var insideY = Math.min(reach, area.height / 4)
    var across = x <= area.x + insideX ? "left" : x >= area.x + area.width - insideX ? "right" : ""
    var down = y <= area.y + insideY ? "top" : y >= area.y + area.height - insideY ? "bottom" : ""

    return down !== "" && across !== "" ? down + "-" + across : down || across || "inside"
}

// A stored selection on a screen that may be smaller now.
function fitted(area, bounds) {
    if (!bigEnough(area))
        return null

    return moved({ x: area.x, y: area.y, width: Math.min(area.width, bounds.width), height: Math.min(area.height, bounds.height) }, 0, 0, bounds)
}

// Where the bar opens for the first time: the middle half of the screen.
function middle(bounds) {
    return { x: Math.round(bounds.width / 4), y: Math.round(bounds.height / 4), width: Math.round(bounds.width / 2), height: Math.round(bounds.height / 2) }
}

// Four boxes that cover the screen except `hole`.
function around(hole, bounds) {
    if (!hole)
        return [{ x: 0, y: 0, width: bounds.width, height: bounds.height }]

    var right = hole.x + hole.width, bottom = hole.y + hole.height

    return [
        { x: 0, y: 0, width: bounds.width, height: hole.y },
        { x: 0, y: bottom, width: bounds.width, height: Math.max(0, bounds.height - bottom) },
        { x: 0, y: hole.y, width: hole.x, height: hole.height },
        { x: right, y: hole.y, width: Math.max(0, bounds.width - right), height: hole.height }
    ]
}

// The selection in the pixels of the picture, which is finer on a scaled screen.
function inPicture(area, bounds, picture) {
    var sx = picture.width / bounds.width, sy = picture.height / bounds.height
    var x = clamp(Math.round(area.x * sx), 0, picture.width - 1), y = clamp(Math.round(area.y * sy), 0, picture.height - 1)

    return {
        x: x,
        y: y,
        width: clamp(Math.round((area.x + area.width) * sx) - x, 1, picture.width - x),
        height: clamp(Math.round((area.y + area.height) * sy) - y, 1, picture.height - y)
    }
}

// grabToImage() makes a picture of the size asked for times the scale of its
// window, in whole numbers only. For `pixels` real pixels: what to `ask` for and
// what comes `out`, which is never more and at most a pixel or two less.
function grabSize(pixels, ratio) {
    var r = ratio > 0 ? ratio : 1

    function side(length) {
        return Math.max(1, Math.floor(length / r + 0.001))
    }

    var ask = { width: side(pixels.width), height: side(pixels.height) }

    return { ask: ask, out: { width: Math.round(ask.width * r), height: Math.round(ask.height * r) } }
}

// ---------------------------------------------------------------------------
// Windows

// The windows that can be seen on a screen, the topmost first, from the list of
// WindowActions.windows() (used last first). `shown`: { id, name, special } of
// the screen: its workspace and the special one over it ("").
function windowsOn(list, screen, shown) {
    function depth(w) {
        return (w.workspace.name === shown.special ? 0 : 4) + (w.state === "fullscreen" || w.state === "maximised" ? 1 : w.pinned ? 0 : w.floating ? 1 : 2)
    }

    return list.filter(function (w) {
        var here = w.pinned || w.workspace.id === shown.id || (shown.special !== "" && w.workspace.name === shown.special)

        return here && w.width > 0 && w.height > 0
            && w.x < screen.x + screen.width && w.x + w.width > screen.x && w.y < screen.y + screen.height && w.y + w.height > screen.y
    }).map(function (w, i) { return { w: w, i: i } }).sort(function (a, b) {
        return depth(a.w) - depth(b.w) || a.i - b.i
    }).map(function (e) {
        return { address: e.w.address, app: e.w.app, title: e.w.title, x: e.w.x - screen.x, y: e.w.y - screen.y, width: e.w.width, height: e.w.height }
    })
}

function windowAt(list, x, y) {
    return list.filter(function (w) { return x >= w.x && x < w.x + w.width && y >= w.y && y < w.y + w.height })[0] || null
}

// `hyprctl -j monitors` -> { name: { id, name, special } }.
function shownWorkspaces(text) {
    var out = {}

    try {
        JSON.parse(text).forEach(function (m) {
            out[String(m.name)] = {
                id: Number((m.activeWorkspace || {}).id) || 0,
                name: String((m.activeWorkspace || {}).name || ""),
                special: String((m.specialWorkspace || {}).name || ""),
                focused: m.focused === true
            }
        })
    } catch (e) {
        return {}
    }

    return out
}

// The part of a window that is on the screen: what a fixed box can record.
function onScreen(area, bounds) {
    return between(area.x, area.y, area.x + area.width, area.y + area.height, bounds)
}

// ---------------------------------------------------------------------------
// Files

var SCRATCH = '"${XDG_RUNTIME_DIR:-/tmp}/dynoshell-capture"'

// The folder of a place as `dir`. For kind "photo" or "video".
function placeScript(options, kind) {
    if (options.place === "desktop")
        return Recording.folderScript("DESKTOP", "Desktop")
    if (options.place === "documents")
        return Recording.folderScript("DOCUMENTS", "Documents")
    if (options.place === "other")
        return 'dir=$1\ncase $dir in "~"|"~/"*) dir=$HOME${dir#"~"};; esac\n'

    return kind === "video"
        ? Recording.folderScript("VIDEOS", "Videos") + 'dir=$dir/ScreenRecordings\n'
        : Recording.folderScript("PICTURES", "Pictures") + 'dir=$dir/Screenshots\n'
}

// Makes the folder and prints the name of the next photo, which is not there
// yet. A photo for the clipboard only goes into a folder of this session.
function photoPathCommand(options, copyOnly) {
    var scratch = copyOnly || options.place === "clipboard"

    return ["bash", "-c",
        'set -euo pipefail\n'
        + (scratch ? 'dir=' + SCRATCH + '\nmkdir -p -m 700 -- "$dir"\nfind "$dir" -maxdepth 1 -name "screenshot-*.png" -mmin +60 -delete\n'
                   : placeScript(options, "photo") + 'mkdir -p -- "$dir"\n')
        + 'name=$dir/screenshot-$(date +%Y%m%d-%H%M%S)\n'
        + 'output=$name.png\n'
        + 'for ((n = 2; n < 100; n++)); do [[ -e $output ]] || break; output=$name-$n.png; done\n'
        + '[[ -w $dir ]]\n'
        + 'printf "%s\\n" "$output"',
        "dynoshell-capture", options.folder]
}

// The one line with an absolute path that such a script printed, or "".
function printedPath(text) {
    var lines = String(text || "").split("\n").filter(function (line) { return /^\/.+\.(png|mkv|mp4|jpg)$/.test(line) })

    return lines.length > 0 ? lines[0] : ""
}

function isVideo(path) {
    return /\.(mp4|mkv)$/.test(path)
}

function fileName(path) {
    return Recording.fileName(path)
}

function folderOf(path) {
    return String(path).replace(/\/[^\/]*$/, "") || "/"
}

// A path as a link: what apps take when a file is dropped on them.
function uri(path) {
    return "file://" + String(path).split("/").map(encodeURIComponent).join("/")
}

// A photo is copied as a picture, a recording as a file.
function copyCommand(path) {
    return isVideo(path)
        ? ["wl-copy", "--type", "text/uri-list", uri(path) + "\r\n"]
        : ["sh", "-c", 'exec wl-copy --type image/png < "$1"', "dynoshell-capture", path]
}

function deleteCommand(path) {
    return ["rm", "-f", "--", path]
}

function folderCommand(path) {
    return ["xdg-open", folderOf(path)]
}

// Satty draws on the photo and puts it back; without it the usual viewer opens.
function editCommand(path) {
    return ["sh", "-c",
        'if command -v satty > /dev/null; then exec satty --filename "$1" --output-filename "$1" --copy-command "wl-copy --type image/png"; fi\n'
        + 'exec xdg-open "$1"', "dynoshell-capture", path]
}

function openCommand(path) {
    return ["xdg-open", path]
}

// ---------------------------------------------------------------------------
// Recording

// Which program records `job` ({ what, address, screen, area, cursor, mic,
// system }): "gsr" for what wf-recorder cannot do (follow a window, leave the
// pointer out, two sounds), else "wf".
function recorderFor(job, hasGsr) {
    return hasGsr && (job.what === "window" || !job.cursor || (job.mic && job.system)) ? "gsr" : "wf"
}

// What was asked for and cannot be done without gpu-screen-recorder.
function missingWithoutGsr(job) {
    var out = []

    if (job.what === "window")
        out.push("the window stays in a fixed box")
    if (!job.cursor)
        out.push("the pointer is in the recording")
    if (job.mic && job.system)
        out.push("only the microphone is recorded")

    return out
}

// The script in scripts/ that asks the portal; `target` as in its header.
function gsrTarget(job) {
    var a = job.area

    return job.what === "window" ? "window:" + job.address.replace(/^0x/, "")
        : job.what === "area" ? "region:" + job.screen + "@" + [a.x, a.y, a.width, a.height].map(Math.round).join(",")
        : "screen:" + job.screen
}

function gsrSound(job) {
    return [job.system ? "default_output" : "", job.mic ? "default_input" : ""].filter(function (s) { return s !== "" }).join("|")
}

// wf-recorder's box, in the coordinates over all screens. Sizes are even: the
// colours of a video come in pairs of pixels.
function geometry(area, screen) {
    function even(n) { return Math.max(2, Math.floor(n / 2) * 2) }

    return Math.round(screen.x + area.x) + "," + Math.round(screen.y + area.y) + " " + even(area.width) + "x" + even(area.height)
}

// $1 folder, $2 target, $3 sound, $4 yes|no pointer, $5 the script.
function gsrCommand(options, job, script) {
    return ["bash", "-c",
        'set -euo pipefail\n' + placeScript(options, "video") + outputScript
        + 'exec bash "$5" "$2" "$output" "$3" "$4"',
        "dynoshell-recording", options.folder, gsrTarget(job), gsrSound(job), job.cursor ? "yes" : "no", script]
}

var outputScript = 'mkdir -p -- "$dir"\n'
    + 'output=$dir/recording-$(date +%Y%m%d-%H%M%S).mkv\n'
    + 'printf "%s\\n" "$output"\n'

// `source`: the microphone, or "". $1 folder, $2 microphone, $3 output, $4 box.
function wfCommand(options, job, source, screen) {
    var sink = job.system && source === ""

    return ["bash", "-c",
        'set -euo pipefail\n' + placeScript(options, "video") + outputScript
        + 'sound=$2\n'
        + (sink ? 'sound=$(pactl get-default-sink).monitor\n' : '')
        + 'exec wf-recorder -f "$output" ' + Recording.VIDEO + ' ${4:+-g "$4"} ${3:+-o "$3"} ${sound:+-C aac "--audio=$sound"}',
        "dynoshell-recording", options.folder, source, job.what === "screen" ? job.screen : "",
        job.what === "screen" ? "" : geometry(job.area, screen)]
}

// ---------------------------------------------------------------------------
// Thumbnail and trimming

// A small picture of a video at `second`; prints its path.
function frameCommand(path, second, width, name) {
    return ["bash", "-c",
        'set -euo pipefail\n'
        + 'dir=' + SCRATCH + '\nmkdir -p -m 700 -- "$dir"\n'
        + 'ffmpeg -nostdin -v error -y -ss "$2" -i "$1" -frames:v 1 -vf "scale=$3:-2" -q:v 3 "$dir/$4.jpg"\n'
        + '[[ -s $dir/$4.jpg ]]\n'
        + 'printf "%s\\n" "$dir/$4.jpg"',
        "dynoshell-capture", path, String(Math.max(0, second)), String(width), name]
}

var LENGTH_ARGS = ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0"]

function lengthCommand(path) {
    return LENGTH_ARGS.concat([path])
}

function seconds(text) {
    var n = parseFloat(String(text).trim())

    return isFinite(n) && n > 0 ? n : 0
}

// Puts the part between two times into a file of its own beside the video and
// prints its name. From the start only the end is cut off, which loses nothing
// and is quick; a start in the middle needs the pictures made again.
function trimCommand(path, from, to) {
    var whole = from <= 0.05

    return ["bash", "-c",
        'set -euo pipefail\n'
        + 'name=${1%.*}-trimmed\nextension=${1##*.}\noutput=$name.$extension\n'
        + 'for ((n = 2; n < 100; n++)); do [[ -e $output ]] || break; output=$name-$n.$extension; done\n'
        + 'part=$output.part.$extension\n'
        + 'trap \'rm -f -- "$part"\' EXIT\n'
        + 'ffmpeg -nostdin -v error -y ' + (whole ? '' : '-ss "$2" ') + '-i "$1" -t "$3" -map 0 '
        + (whole ? '-c copy' : '-c:v libx264 -preset veryfast -crf 18 -pix_fmt yuv420p -c:a copy') + ' -movflags +faststart "$part"\n'
        + '[[ -s $part ]]\n'
        + 'mv -- "$part" "$output"\n'
        + 'printf "%s\\n" "$output"',
        "dynoshell-capture", path, String(Math.max(0, from)), String(Math.max(0.1, to - Math.max(0, from)))]
}

// "0:07.4", "12:03.0".
function clock(second) {
    var tenths = Math.max(0, Math.round(second * 10))
    var rest = Math.floor(tenths / 10) % 60

    return Math.floor(tenths / 600) + ":" + (rest < 10 ? "0" : "") + rest + "." + tenths % 10
}
