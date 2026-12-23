.pragma library

// Screen recording: where the video went and the notice that says so.
// Pure; tested in tests/unit/recording.test.cjs.

// The recording script prints the file it writes to, then wf-recorder takes
// over standard output; the path is the first line that names a .mkv file.
function savedPath(stdoutText) {
    var lines = String(stdoutText || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].trim()
        if (/\.mkv$/.test(line))
            return line
    }
    return ""
}

function fileName(path) {
    var parts = String(path || "").split("/")
    return parts[parts.length - 1]
}

// forced: wf-recorder ignored the stop request and had to be ended. With the
// microphone that always happens (a wf-recorder limit), so it is no warning.
function noticeCommand(path, forced, withMic) {
    var name = fileName(path)
    var where = name !== "" ? name : "the recordings folder"
    if (forced && !withMic)
        return ["notify-send", "--app-name=DynoShell", "--urgency=normal", "--icon=media-record",
                "Recording stopped", "The recorder did not finish by itself, so it was stopped. Saved as " + where
                + "; the last second may be missing."]
    return ["notify-send", "--app-name=DynoShell", "--urgency=low", "--icon=media-record",
            "Recording saved", "Saved as " + where + "."]
}
