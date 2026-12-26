.pragma library

// Pure helpers for the clipboard history (InputManager, ClipboardPage): what a
// line of `cliphist list` is (text, a picture, files), the commands that put
// it back, and how it is pasted. No I/O (tests/unit/clipboard-items.test.cjs).

// =================================
// THE LIST
// =================================

var MIME = /^[a-z]+\/[A-Za-z0-9.+-]+(;.*)?$/
var PICTURE = /^\[\[ ?binary data (.*?) ?(png|jpe?g|gif|bmp|webp|tiff?|avif|jxl)(?: (\d+)x(\d+))? ?\]\]/i

function pictureMime(format) {
    var f = String(format).toLowerCase()
    return "image/" + (f === "jpg" ? "jpeg" : f === "tif" ? "tiff" : f)
}

// The path of a file:// address, "" for anything else.
function uriToPath(uri) {
    var m = /^file:\/\/(?:localhost)?(\/.*)$/.exec(String(uri).trim())
    if (!m)
        return ""
    try {
        return decodeURIComponent(m[1])
    } catch (e) {
        return m[1]
    }
}

function baseName(path) {
    var p = String(path).replace(/\/+$/, "")
    return p.slice(p.lastIndexOf("/") + 1) || "/"
}

function folderOf(path) {
    var p = String(path).replace(/\/+$/, "")
    return p.slice(0, p.lastIndexOf("/")) || "/"
}

// "/home/me/x" -> "~/x"
function shortPath(path, home) {
    var h = String(home || "")
    if (h !== "" && (path === h || path.indexOf(h + "/") === 0))
        return "~" + path.slice(h.length)
    return path
}

// One line of the list. cliphist shortens a preview, so of files only the
// first name is sure here; `files` (parseFiles) has the rest.
function item(id, mime, preview) {
    var text = String(preview)
    var known = MIME.test(mime) ? mime : ""
    var out = { id: id, mime: known, preview: text, kind: "text", title: text || "Clipboard item",
                subtitle: "Text", search: text.toLowerCase() }
    var picture = PICTURE.exec(text)

    if (picture || known.indexOf("image/") === 0 || /^\[image/i.test(text)) {
        out.kind = "image"
        if (picture) {
            out.mime = known || pictureMime(picture[2])
            out.title = picture[2].toUpperCase() + (picture[3] ? ", " + picture[3] + " x " + picture[4] : "")
            out.subtitle = "Image" + (picture[1] ? ", " + picture[1] : "")
        } else {
            out.subtitle = "Image"
        }
        out.search = (out.title + " image picture " + text).toLowerCase()
    } else if (/^file:\/\/\S*\/\S*/.test(text)) {
        out.kind = "files"
        out.mime = "text/uri-list"
        // The end of a long address is cut off: its name comes with the files.
        out.title = /…$/.test(text.split(/\s/)[0]) ? "File" : baseName(uriToPath(text.split(/\s/)[0]))
        out.subtitle = "File"
        out.search = text.split(/\s+/).map(uriToPath).concat("file folder").join(" ").toLowerCase()
    }
    out.isImage = out.kind === "image"
    return out
}

// `plain`: the list has no column with the type.
function parseList(output, plain) {
    var items = []
    var lines = String(output).split(/\r?\n/)

    for (var i = 0; i < lines.length; i++) {
        var fields = lines[i].split("\t")
        if (fields.length < 2 || !/^\d+$/.test(fields[0]))
            continue
        var typed = !plain && fields.length > 2 && (MIME.test(fields[1]) || fields[1] === "unknown")
        items.push(item(fields[0], typed ? fields[1] : "", fields.slice(typed ? 2 : 1).join("\t")))
    }
    return items
}

// An entry gets another id when it is copied again. The entry a line that is
// gone has become, or null when that is not sure (pictures look alike).
function successor(items, gone) {
    var same = items.filter(function(it) { return it.preview === gone.preview && it.kind === gone.kind })
    return same.length === 1 ? same[0] : null
}

// =================================
// FILES
// =================================

function parseUris(text) {
    return String(text).split(/\r?\n/).filter(function(line) { return uriToPath(line) !== "" })
        .map(function(line) { return line.trim() })
}

// `found`: one letter per address: d(irectory), f(ile) or - (not there).
function parseFiles(uris, found) {
    var letters = String(found).split(/\r?\n/)
    return uris.map(function(uri, i) {
        var path = uriToPath(uri)
        return { uri: uri, path: path, name: baseName(path), folder: letters[i] === "d",
                 there: letters[i] === "d" || letters[i] === "f",
                 picture: letters[i] === "f" && /\.(png|jpe?g|gif|bmp|webp|svg)$/i.test(path) }
    })
}

function filesTitle(files) {
    return files.length === 1 ? files[0].name : files[0].name + " and " + (files.length - 1) + " more"
}

function filesSubtitle(files, home) {
    var there = files.filter(function(f) { return f.there }).length
    var place = shortPath(folderOf(files[0].path), home)

    if (there === 0)
        return "Not found - " + place
    if (there < files.length)
        return (files.length - there) + " of " + files.length + " not found - " + place
    return (files.length > 1 ? files.length + " items" : files[0].folder ? "Folder" : "File") + " - " + place
}

// A path as one word for a shell.
function shellWord(path) {
    return /^[A-Za-z0-9_\/.,+@%:=-]+$/.test(path) ? path : "'" + String(path).replace(/'/g, "'\\''") + "'"
}

// =================================
// COMMANDS
// =================================

// The entry is read completely before the clipboard is touched: a pipe into
// wl-copy would empty the clipboard when the entry is gone. 3: it is gone.
var COPY_ENTRY = 'umask 077; t=$(mktemp "${XDG_RUNTIME_DIR:-/tmp}/dynoshell-clip.XXXXXX") || exit 1; trap \'rm -f "$t"\' EXIT; '
    + 'cliphist decode "$1" >"$t" 2>/dev/null && [ -s "$t" ] || exit 3; '
    + 'if [ -n "$2" ]; then wl-copy --type "$2" <"$t"; else wl-copy <"$t"; fi'

function copyEntry(it) {
    return ["sh", "-c", COPY_ENTRY, "clipboard", String(it.id), it.kind === "text" ? "text/plain" : it.mime]
}

function copyText(text) {
    return ["sh", "-c", 'printf "%s" "$1" | wl-copy --type text/plain', "clipboard", String(text)]
}

function copyFiles(files) {
    return ["sh", "-c", 'printf "%s\\r\\n" "$@" | wl-copy --type text/uri-list', "clipboard"]
        .concat(files.map(function(f) { return f.uri }))
}

// Paths for a terminal. Marked like a secret, so that the history does not
// get a second entry for the same files.
function copyPaths(files) {
    return ["sh", "-c", 'printf "%s" "$1" | wl-copy --sensitive --type text/plain', "clipboard",
            files.map(function(f) { return shellWord(f.path) }).join(" ")]
}

function readEntry(id) {
    return ["cliphist", "decode", String(id)]
}

function lookAtFiles(uris) {
    return ["sh", "-c", 'for p; do if [ -d "$p" ]; then echo d; elif [ -e "$p" ]; then echo f; else echo -; fi; done', "clipboard"]
        .concat(uris.map(uriToPath))
}

// Pictures of the rows, only while the popup is open. $XDG_RUNTIME_DIR is the
// person's own and in memory.
var PICTURE_FILE = 'umask 077; d="${XDG_RUNTIME_DIR:?}/dynoshell-clipboard"; mkdir -p "$d" && cliphist decode "$1" >"$d/$1" 2>/dev/null && [ -s "$d/$1" ] && printf %s "$d/$1"'

function pictureFile(id) {
    return ["sh", "-c", PICTURE_FILE, "clipboard", String(id)]
}

function dropPictures() {
    return ["sh", "-c", 'rm -rf -- "${XDG_RUNTIME_DIR:?}/dynoshell-clipboard"']
}

// =================================
// PASTING
// =================================

var TERMINALS = ["alacritty", "kitty", "foot", "footclient", "ghostty", "wezterm", "wezterm-gui", "konsole", "yakuake",
    "gnome-terminal", "gnome-terminal-server", "terminal", "console", "kgx", "ptyxis", "blackbox", "tilix", "terminator",
    "guake", "xfce4-terminal", "mate-terminal", "lxterminal", "qterminal", "deepin-terminal", "cosmicterm", "cosmic-term",
    "contour", "rio", "warp", "tabby", "hyper", "waveterm", "termite", "st", "st-256color", "xterm", "urxvt", "cool-retro-term"]

// `chosen`: the terminal of Settings > Keyboard.
function isTerminal(windowClass, chosen) {
    var name = String(windowClass || "").toLowerCase()
    var last = name.slice(name.lastIndexOf(".") + 1)
    var own = baseName(String(chosen || "").toLowerCase())

    return TERMINALS.indexOf(name) >= 0 || TERMINALS.indexOf(last) >= 0 || (chosen ? name === own || last === own : false)
}

// `hyprctl activewindow -j`: { address, terminal }, or null without a window.
function target(json, chosen) {
    try {
        var w = JSON.parse(json)
        if (!w || !/^0x[0-9a-f]+$/.test(w.address))
            return null
        return { address: w.address, terminal: isTerminal(w.class, chosen) || isTerminal(w.initialClass, chosen) }
    } catch (e) {
        return null
    }
}

// A terminal takes text with Ctrl+Shift+V. A picture goes with Ctrl+V: the
// programs in a terminal that take one (Claude Code) listen to that.
function pasteLua(to, kind) {
    var mods = to.terminal && kind !== "image" ? "CTRL SHIFT" : "CTRL"
    return 'hl.dispatch(hl.dsp.send_shortcut({ mods = "' + mods + '", key = "V", window = "address:' + to.address + '" }))'
}
