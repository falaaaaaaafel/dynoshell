pragma Singleton
import QtQuick
import Quickshell.Hyprland

// Fake operating system for service tests: records every command and models
// Mako's Do Not Disturb mode and a long-running idle inhibitor.
QtObject {
    id: root

    property var log: []
    property bool dndOn: false
    property string notificationsJson: "[]"   // what `makoctl list -j` prints
    property var longRunning: []

    // Screen brightness / volume model (SystemLevelsManager tests).
    property bool hasInternalPanel: true
    property int internalPercent: 50
    property var ddcDisplays: []          // [{ bus, max, value }]
    property real wpctlVolume: 0.45
    // Non-empty: `wpctl get-volume` fails with this error (no output device).
    property string wpctlError: ""
    // While true, set commands stay "running" until release() is called.
    property bool holdSets: false
    property var held: []
    // `pactl subscribe` model: broken = exits at once (missing tool).
    property bool pactlBroken: false
    // What `pactl list short sources` / `source-outputs` print (PrivacyManager tests).
    property string pactlSources: ""
    property string pactlRecorders: ""
    // A fake sound server for `pactl --format=json ...` (AudioDevicesManager):
    // { defaultSink, defaultSource, sinks: [{ index, name, description, volume, mute }],
    //   sources: [... monitor: true for a monitor], streams: [{ index, app, volume, mute }] }.
    property var audio: null
    property int audioExit: 0                // non-zero: every JSON read fails
    property string audioError: ""
    function audioVolume(percent) { return { "front-left": { value: 0, value_percent: percent + "%", db: "" } } }
    function audioJson(what) {
        if (what === "info")
            return JSON.stringify({ server_name: "fake", default_sink_name: audio.defaultSink, default_source_name: audio.defaultSource })
        if (what === "sinks" || what === "sources")
            return JSON.stringify(audio[what].map(d => ({ index: d.index, name: d.name, description: d.description, mute: d.mute === true,
                volume: audioVolume(d.volume), monitor_source: d.monitor ? "of-a-sink" : "", properties: d.properties || {} })))
        if (what === "sink-inputs")
            return JSON.stringify(audio.streams.map(st => ({ index: st.index, sink: 0, corked: false, mute: st.mute === true,
                volume: audioVolume(st.volume), properties: { "application.name": st.app } })))
        return "[]"
    }
    function audioSet(cmd) {
        const find = (list, key) => list.find(d => d.name === key || String(d.index) === key)
        const verb = cmd[1], key = String(cmd[2]), arg = String(cmd[3])
        if (verb === "set-default-sink") audio.defaultSink = key
        else if (verb === "set-default-source") audio.defaultSource = key
        else if (verb === "set-sink-volume" || verb === "set-source-volume") { const d = find(audio[verb === "set-sink-volume" ? "sinks" : "sources"], key); if (d) d.volume = parseInt(arg) }
        else if (verb === "set-sink-mute" || verb === "set-source-mute") { const d = find(audio[verb === "set-sink-mute" ? "sinks" : "sources"], key); if (d) d.mute = arg === "1" }
        else if (verb === "set-sink-input-volume") { const d = find(audio.streams, key); if (d) d.volume = parseInt(arg) }
        else if (verb === "set-sink-input-mute") { const d = find(audio.streams, key); if (d) d.mute = arg === "1" }
    }

    // Hyprland model (KeybindingsManager tests): `hyprctl eval` runs Lua text;
    // only hl.bind / hl.unbind are understood. hyprBinds: key text -> [commands].
    property var hyprBinds: ({})
    property string hyprReply: "ok"       // what `hyprctl eval` prints
    property int hyprExit: 0
    property bool hyprHang: false         // the call never answers
    property var hyprEvals: []            // every Lua text `hyprctl eval` received
    property int hyprReloads: 0           // `hyprctl reload` calls
    property var hyprOptions: ({})        // `hyprctl -j getoption` answers: "input:repeat_rate" -> JSON text
    property var hyprOptionsAfterReload: null  // when set, `hyprctl reload` replaces hyprOptions with this
    // Shortcut capture: the person's own binds (`hyprctl -j binds` entries), the
    // current submap and the submaps that exist (each emits Hyprland's `submap` event).
    property var hyprUserBinds: []
    property string hyprSubmap: ""
    property var hyprSubmaps: ({})
    property int hyprBindsExit: 0
    property bool hyprBindsHang: false
    property bool holdReads: false             // `getoption` answers wait for releaseReads()
    property var heldReads: []
    function releaseReads() {
        const pending = heldReads
        heldReads = []
        pending.forEach(r => finish(r.proc, 0, r.text))
    }
    property int layoutExit: 0            // exit code of the InputManager layout-writing script
    property var files: ({})              // FileView.setText: path -> text
    property string passwdLine: ""        // what `getent passwd <user>` prints ("" = no such user)
    property int fileWrites: 0

    // Lock screen test: whether a new ScreencopyView already has its frame.
    property bool screencopyReady: true

    // Shell start test: every IpcHandler by target, every WlSessionLock.
    property var ipc: ({})
    property var sessionLocks: []

    // NetworkManager model (NetworkDetailsManager tests). nmHandler(cmd, stdin)
    // returns { code, out, err }, or null when the call never answers.
    // nmMissing = the program is not installed (the process just stops).
    property var nmHandler: null
    property bool nmMissing: false
    property var nmCalls: []              // [{ cmd, stdin, env }] in order
    property int nmRunning: 0             // calls running at once (must never pass 1)
    property int nmMaxRunning: 0
    property var nmHung: []

    function startNm(proc, cmd) {
        nmCalls = nmCalls.concat([{ cmd: cmd, stdin: "", env: proc.environment }])
        const index = nmCalls.length - 1
        nmRunning++
        nmMaxRunning = Math.max(nmMaxRunning, nmRunning)
        if (nmMissing) {
            Qt.callLater(() => { nmRunning--; proc.running = false })   // no `exited`, like a real failed start
            return
        }
        // The answer is read when the call finishes, after standard input was written.
        Qt.callLater(() => {
            const stdin = proc.written
            nmCalls[index].stdin = stdin
            const reply = nmHandler ? nmHandler(cmd, stdin) : { code: 127, out: "", err: "nmcli: not found" }
            if (reply === null) {
                nmHung.push(proc)             // stays running until the manager stops it
                return
            }
            nmRunning--
            finish(proc, reply.code, reply.out || "", reply.err || "")
        })
    }

    function evalLua(lua) {
        hyprEvals = hyprEvals.concat([lua])
        let m = /^hl\.unbind\("([^"]*)"\)$/.exec(lua)
        if (m) {
            const next = Object.assign({}, hyprBinds)
            delete next[m[1]]
            hyprBinds = next
            return ""
        }
        if (lua.indexOf("hl.dsp.submap(") >= 0) {
            const def = /hl\.define_submap\("([^"]+)"/.exec(lua)
            if (def) {
                const defined = Object.assign({}, hyprSubmaps)
                defined[def[1]] = (defined[def[1]] || 0) + 1
                hyprSubmaps = defined
            }
            // The last submap dispatch of the chunk decides (the safety timer is not modelled).
            const enter = /hl\.dispatch\(hl\.dsp\.submap\("([^"]+)"\)\)/.exec(lua)
            if (enter) {
                const name = enter[1] === "reset" ? "" : enter[1]
                if (name !== "" && !hyprSubmaps[name])
                    return "error: Cannot set submap " + name + ", submap doesn't exist (wasn't registered!)"
                setSubmap(name)
            }
            return ""
        }
        m = /^hl\.bind\("([^"]*)", hl\.dsp\.exec_cmd\("(.*)"\)(?:, \{ description = "[^"]*" \})?\)$/.exec(lua)
        if (m) {
            const next = Object.assign({}, hyprBinds)
            next[m[1]] = (next[m[1]] || []).concat([m[2]])
            hyprBinds = next
        }
        return ""
    }

    // Hyprland changes submap and announces it on its event socket.
    function setSubmap(name) {
        hyprSubmap = name
        Qt.callLater(() => Hyprland.rawEvent({ name: "submap", data: name }))
    }

    // `hyprctl -j binds`: the person's binds plus DynoShell's own (by description).
    function bindsJson() {
        const own = Object.keys(hyprBinds).map(keys => {
            const parts = keys.split(" + ")
            const bits = { SUPER: 64, SHIFT: 1, CTRL: 4, ALT: 8 }
            const mask = parts.slice(0, -1).reduce((m, p) => m | (bits[p] || 0), 0)
            return { modmask: mask, key: parts[parts.length - 1], submap: "", mouse: false,
                     catch_all: false, description: "DynoShell: x", dispatcher: "function: 0x1", arg: "1" }
        })
        return JSON.stringify(hyprUserBinds.concat(own))
    }

    function pactlProcs() { return longRunning.filter(p => p.command[0] === "pactl") }

    // Feeds one output line to the running `pactl subscribe`.
    function emitPactl(line) {
        pactlProcs().forEach(p => p.stdout.read(line))
    }

    // The running `pactl subscribe` dies on its own (no change to `running`).
    function killPactl() {
        pactlProcs().forEach(p => {
            longRunning.splice(longRunning.indexOf(p), 1)
            Qt.callLater(() => p.exited(1, 0))
        })
    }

    // Language centre model (LanguageManager tests).
    property var localeValues: ({ LANG: "en_US.UTF-8" })   // what `localectl status` shows
    property string localeList: "C.UTF-8\nde_DE.UTF-8\nen_US.UTF-8\nid_ID.UTF-8\n"
    property int localeExit: 0           // non-zero: every localectl call fails
    property string localeError: ""
    property bool localeHang: false      // `localectl set-locale` never answers (password window left open)
    property bool fcitxUp: true          // fcitx5 answers on the session bus
    property int fcitxStateValue: 2
    property string fcitxCurrentName: "keyboard-us"
    property var fcitxGroupItems: [["keyboard-us", ""], ["mozc", ""]]
    property var fcitxAll: [["keyboard-us", "English (US)", "", "input-keyboard", "en", "en", false],
                            ["mozc", "Mozc", "Mozc", "fcitx-mozc", "あ", "ja", true],
                            ["pinyin", "Pinyin", "拼音", "fcitx-pinyin", "拼", "zh_CN", true]]
    property int fcitxSetExit: 0
    property string dictionaryListing: "en_US.aff\nen_US.dic\nde_DE_frami.dic\nhyph_de.dic\n"

    function startLanguage(proc, cmd) {
        if (cmd[0] === "localectl") {
            if (localeExit !== 0)
                return finish(proc, localeExit, "", localeError)
            if (cmd[1] === "status") {
                const lines = Object.keys(localeValues).map((k, i) => (i === 0 ? "System Locale: " : "               ") + k + "=" + localeValues[k])
                return finish(proc, 0, lines.join("\n") + "\n    VC Keymap: us\n")
            }
            if (cmd[1] === "list-locales")
                return finish(proc, 0, localeList)
            if (cmd[1] === "set-locale") {
                if (localeHang)
                    return
                const next = {}
                cmd.slice(2).forEach(a => { const at = a.indexOf("="); next[a.slice(0, at)] = a.slice(at + 1) })
                return finish(proc, 0, "", "", () => { localeValues = next })
            }
        } else if (cmd[0] === "busctl") {
            if (!fcitxUp)
                return finish(proc, 1, "", "Call failed: The name org.fcitx.Fcitx5 was not provided by any .service files\n")
            const method = cmd[7]
            const answer = data => finish(proc, 0, JSON.stringify(data))
            if (method === "State") return answer({ type: "i", data: [fcitxStateValue] })
            if (method === "CurrentInputMethodGroup") return answer({ type: "s", data: ["Default"] })
            if (method === "InputMethodGroupInfo") return answer({ type: "sa(ss)", data: ["keyboard-us", fcitxGroupItems] })
            if (method === "CurrentInputMethod") return answer({ type: "s", data: [fcitxCurrentName] })
            if (method === "AvailableInputMethods") return answer({ type: "a(ssssssb)", data: [fcitxAll] })
            if (method === "SetCurrentIM") return finish(proc, 0, "", "", () => { fcitxCurrentName = cmd[9] })
            if (method === "Toggle") return finish(proc, 0, "", "", () => { fcitxStateValue = fcitxStateValue === 2 ? 1 : 2 })
            if (method === "Configure") return finish(proc, 0, "")
            if (method === "SetInputMethodGroupInfo") {
                if (fcitxSetExit !== 0)
                    return finish(proc, fcitxSetExit, "", "Call failed: Access denied\n")
                const count = Number(cmd[11])
                const items = []
                for (let i = 0; i < count; i++)
                    items.push([cmd[12 + i * 2], cmd[13 + i * 2]])
                return finish(proc, 0, "", "", () => { fcitxGroupItems = items })
            }
            return finish(proc, 1, "", "Unknown method " + method + "\n")
        } else if (cmd[0] === "cat" && cmd[1] === "--") {
            const text = files[String(cmd[2])]
            return text === undefined ? finish(proc, 1, "", "cat: " + cmd[2] + ": No such file or directory\n") : finish(proc, 0, text)
        } else if (cmd[0] === "sh" && String(cmd[2]).indexOf("hunspell") >= 0) {
            return finish(proc, 0, dictionaryListing)
        }
        return false
    }

    function reset() {
        pactlBroken = false; pactlSources = ""; pactlRecorders = ""
        audio = null; audioExit = 0; audioError = ""
        log = []; dndOn = false; notificationsJson = "[]"; longRunning = []
        hyprBinds = ({}); hyprReply = "ok"; hyprExit = 0; hyprHang = false; files = ({}); fileWrites = 0; passwdLine = ""
        hyprUserBinds = []; hyprSubmap = ""; hyprSubmaps = ({}); hyprBindsExit = 0; hyprBindsHang = false
        hyprEvals = []; hyprReloads = 0; hyprOptions = ({}); hyprOptionsAfterReload = null; holdReads = false; heldReads = []; layoutExit = 0
        hasInternalPanel = true; internalPercent = 50; ddcDisplays = []
        wpctlVolume = 0.45; wpctlError = ""; holdSets = false; held = []
        screencopyReady = true
        nmHandler = null; nmMissing = false; nmCalls = []; nmRunning = 0; nmMaxRunning = 0; nmHung = []
        localeValues = ({ LANG: "en_US.UTF-8" }); localeExit = 0; localeError = ""; localeHang = false
        fcitxUp = true; fcitxStateValue = 2; fcitxCurrentName = "keyboard-us"; fcitxGroupItems = [["keyboard-us", ""], ["mozc", ""]]; fcitxSetExit = 0
    }

    function release() {
        const pending = held
        held = []
        pending.forEach(entry => finish(entry.proc, 0, undefined, undefined, entry.apply))
    }

    function ddcDisplay(bus) { return ddcDisplays.find(d => d.bus === bus) }

    function finish(proc, code, stdoutText, errorText, apply) {
        Qt.callLater(() => {
            if (apply)
                apply()
            if (stdoutText !== undefined && proc.stdout) {
                proc.stdout.text = stdoutText
                proc.stdout.streamFinished()
            }
            if (errorText !== undefined && proc.stderr)
                proc.stderr.text = errorText
            proc.running = false
            proc.exited(code, 0)
        })
    }

    // Set commands can be held back to test coalescing.
    function finishSet(proc, apply) {
        if (holdSets)
            held.push({ proc: proc, apply: apply })
        else
            finish(proc, 0, undefined, undefined, apply)
    }

    function start(proc) {
        const cmd = proc.command || []
        log.push(cmd.join(" "))

        if (cmd[0] === "localectl" || cmd[0] === "busctl" || (cmd[0] === "cat" && cmd[1] === "--")
            || (cmd[0] === "sh" && String(cmd[2]).indexOf("hunspell") >= 0)) {
            startLanguage(proc, cmd)
        } else if (cmd[0] === "nmcli"
            || (cmd[0] === "sh" && cmd[1] === "-c" && (String(cmd[2]).indexOf("passwd-file") >= 0 || String(cmd[2]).indexOf("wl-copy") >= 0))) {
            startNm(proc, cmd)
        } else if (cmd[0] === "hyprctl" && cmd[1] === "eval") {
            if (hyprHang)
                return
            if (hyprReply === "ok" && hyprExit === 0) {
                const error = evalLua(String(cmd[2]))
                finish(proc, 0, (error || "ok") + "\n")
                return
            }
            finish(proc, hyprExit, hyprReply + "\n")
        } else if (cmd[0] === "hyprctl" && cmd[1] === "-j" && cmd[2] === "binds") {
            if (hyprBindsHang)
                return
            finish(proc, hyprBindsExit, hyprBindsExit === 0 ? bindsJson() : "", hyprBindsExit === 0 ? "" : "hyprctl: no socket")
        } else if (cmd[0] === "hyprctl" && cmd[1] === "submap") {
            finish(proc, 0, (hyprSubmap === "" ? "default" : hyprSubmap) + "\n")
        } else if (cmd[0] === "hyprctl" && cmd[1] === "devices") {
            finish(proc, 0, '{"keyboards":[{"name":"fake-keyboard","main":true,"active_keymap":"English (US)"}]}')
        } else if (cmd[0] === "hyprctl" && cmd[1] === "getoption") {
            finish(proc, 0, hyprOptions[String(cmd[2])] || (String(cmd[2]) === "input:kb_variant" ? '{"str":""}' : '{"str":"us,id"}'))
        } else if (cmd[0] === "hyprctl" && cmd[1] === "reload") {
            if (hyprHang)
                return
            if (hyprExit === 0 && hyprReply === "ok") {
                hyprReloads++
                // A reload makes Hyprland forget run-time options: it holds the person's own config again.
                if (hyprOptionsAfterReload !== null)
                    hyprOptions = hyprOptionsAfterReload
            }
            finish(proc, hyprExit, hyprReply + "\n")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("input.lua.tmp") >= 0) {
            // InputManager writing the keyboard layouts (cmd[3]=program name, 4=dir, 5=lua, 6=file text).
            if (layoutExit === 0)
                files[String(cmd[4]) + "/input.lua"] = String(cmd[6])
            finish(proc, layoutExit, "")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("getoption") >= 0) {
            // One answer per option, in order (an unknown option gives an empty line).
            const answer = cmd.slice(4).map(name => hyprOptions[name] || "").join("\n") + "\n"
            if (holdReads)
                heldReads.push({ proc: proc, text: answer })   // the answer is what Hyprland holds NOW
            else
                finish(proc, 0, answer)
        } else if (cmd[0] === "makoctl" && cmd[1] === "mode" && cmd.length === 2) {
            finish(proc, 0, dndOn ? "default\ndo-not-disturb\n" : "default\n")
        } else if (cmd[0] === "makoctl" && cmd[1] === "list") {
            finish(proc, 0, notificationsJson)
        } else if (cmd[0] === "pactl" && cmd[1] === "--format=json") {
            if (audioExit !== 0 || audio === null)
                finish(proc, audioExit !== 0 ? audioExit : 1, "", audioError !== "" ? audioError : "Connection failure: Connection refused\n")
            else
                finish(proc, 0, audioJson(cmd[2] === "info" ? "info" : String(cmd[3])))
        } else if (cmd[0] === "pactl" && String(cmd[1]).indexOf("set-") === 0) {
            finishSet(proc, () => { if (audio) audioSet(cmd) })
        } else if (cmd[0] === "pactl" && cmd[1] === "list") {
            finish(proc, pactlBroken ? 1 : 0, cmd[3] === "sources" ? pactlSources : pactlRecorders)
        } else if (cmd[0] === "pactl" && pactlBroken) {
            Qt.callLater(() => proc.exited(127, 0))
        } else if (cmd[0] === "dbus-monitor" || cmd[0] === "pactl") {
            longRunning.push(proc)
        } else if (cmd[0] === "makoctl" && cmd[1] === "mode" && cmd[2] === "-t") {
            dndOn = !dndOn
            finish(proc, 0)
        } else if (cmd[0] === "brightnessctl" && cmd[1] !== "--class=backlight") {
            // Without the class filter a real brightnessctl would also touch LEDs.
            finish(proc, 1, "")
        } else if (cmd[0] === "brightnessctl" && cmd[2] === "-m") {
            if (hasInternalPanel)
                finish(proc, 0, "kbd_backlight,leds,0,0%,3\nintel_backlight,backlight," + internalPercent * 10 + "," + internalPercent + "%,1000\n")
            else
                finish(proc, 1, "")
        } else if (cmd[0] === "brightnessctl" && cmd[2] === "set") {
            const value = parseInt(cmd[3])
            finishSet(proc, () => { internalPercent = value })
        } else if (cmd[0] === "wpctl" && cmd[1] === "get-volume") {
            if (wpctlError !== "")
                finish(proc, 1, "", wpctlError + "\n")
            else
                finish(proc, 0, "Volume: " + wpctlVolume.toFixed(2) + "\n")
        } else if (cmd[0] === "wpctl" && cmd[1] === "set-volume") {
            const level = parseFloat(cmd[cmd.length - 1])
            finishSet(proc, () => { wpctlVolume = level })
        } else if (cmd[0] === "ddcutil" && cmd[1] === "detect") {
            finish(proc, 0, ddcDisplays.map((d, i) => "Display " + (i + 1) + "\n   I2C bus:  /dev/i2c-" + d.bus + "\n   Monitor:  FAK:Fake " + d.bus + ":1\n").join("\n"))
        } else if (cmd[0] === "ddcutil" && cmd[3] === "getvcp") {
            const display = ddcDisplay(parseInt(cmd[2]))
            finish(proc, display ? 0 : 1, display ? "VCP 10 C " + display.value + " " + display.max + "\n" : "")
        } else if (cmd[0] === "sh" && cmd[1] === "-c" && String(cmd[2]).indexOf("setvcp") >= 0) {
            const targets = cmd.slice(4)
            finishSet(proc, () => targets.forEach(t => {
                const parts = t.split(":")
                const display = ddcDisplay(parseInt(parts[0]))
                if (display)
                    display.value = parseInt(parts[1])
            }))
        } else if (cmd[0] === "getent" && cmd[1] === "passwd") {
            finish(proc, passwdLine !== "" ? 0 : 2, passwdLine)
        } else if (cmd[0] === "systemd-inhibit") {
            longRunning.push(proc)       // stays "running" until stopped
        } else {
            finish(proc, 0, "")
        }
    }

    function stop(proc) {
        const hung = nmHung.indexOf(proc)
        if (hung >= 0) {
            nmHung.splice(hung, 1)
            nmRunning--
        }
        const index = longRunning.indexOf(proc)
        if (index < 0)
            return
        longRunning.splice(index, 1)
        Qt.callLater(() => proc.exited(0, 0))
    }
}
