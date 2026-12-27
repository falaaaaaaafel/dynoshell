#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/Capture.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
const same = (a, b) => assert.deepEqual(plain(a), b);
let cases = 0;
const check = (fn) => { fn(); cases++; };

// ---- options: whatever is stored, the result can be used
check(() => same(m.parseOptions('{}'), plain(m.DEFAULTS)));
for (const bad of ['', 'nonsense', '[]', 'null', '3', '{"timer":7,"place":"moon","mic":"yes","area":{"x":"a"},"mode":"x","folder":"rm -rf","screen":4}'])
    check(() => same(m.parseOptions(bad), plain(m.DEFAULTS)));
check(() => {
    const text = m.withOptions('{}', { timer: 5, place: 'desktop', mic: true, area: { x: 1, y: 2, width: 30, height: 40 }, screen: 'DP-1' });
    const now = m.parseOptions(text);
    assert.equal(now.timer, 5);
    assert.equal(now.place, 'desktop');
    assert.equal(now.mic, true);
    same(now.area, { x: 1, y: 2, width: 30, height: 40 });
    assert.equal(m.parseOptions(m.withOptions(text, { timer: 9 })).timer, 0);
});
// "Other folder" without a folder is no place.
check(() => assert.equal(m.parseOptions('{"place":"other"}').place, 'default'));
check(() => assert.equal(m.parseOptions('{"place":"other","folder":"~/Shots"}').place, 'other'));
for (const [text, ok] of [['/a b', true], ['~/x', true], ['~', true], ['x', false], ['~me/x', false], ['/a\nb', false], ['', false], [null, false]])
    check(() => assert.equal(m.folderOk(text), ok, String(text)));
check(() => assert.equal(m.mode('video-window').kind, 'video'));
check(() => assert.equal(m.mode('nothing').id, 'photo-area'));

// ---- the selection
const screen = { width: 1000, height: 600 };
check(() => same(m.between(300, 200, 100, 50, screen), { x: 100, y: 50, width: 200, height: 150 }));
check(() => same(m.between(-50, -5, 2000, 900, screen), { x: 0, y: 0, width: 1000, height: 600 }));
const area = { x: 100, y: 100, width: 200, height: 100 };
check(() => same(m.moved(area, -500, 900, screen), { x: 0, y: 500, width: 200, height: 100 }));
check(() => same(m.resized(area, 'right', 50, 99, screen), { x: 100, y: 100, width: 250, height: 100 }));
check(() => same(m.resized(area, 'top-left', -20, -10, screen), { x: 80, y: 90, width: 220, height: 110 }));
// Past the edge across from it.
check(() => same(m.resized(area, 'left', 300, 0, screen), { x: 300, y: 100, width: 100, height: 100 }));
check(() => { const r = m.resized(area, 'right', -200, 0, screen); assert.ok(m.bigEnough(r)); });
check(() => { const r = m.resized({ x: 990, y: 0, width: 10, height: 50 }, 'left', 10, 0, screen); assert.ok(r.x + r.width <= 1000 && r.width >= 8); });
for (const [x, y, part] of [[100, 150, 'left'], [300, 150, 'right'], [200, 95, 'top'], [200, 205, 'bottom'], [98, 98, 'top-left'], [305, 205, 'bottom-right'],
    [200, 150, 'inside'], [50, 50, ''], [320, 150, '']])
    check(() => assert.equal(m.partAt(area, x, y, 9), part, `${x},${y}`));
// The middle of a small one still moves it.
check(() => assert.equal(m.partAt({ x: 0, y: 0, width: 16, height: 16 }, 8, 8, 9), 'inside'));
check(() => assert.equal(m.partAt(null, 1, 1, 9), ''));
check(() => same(m.fitted({ x: 1500, y: 0, width: 1200, height: 100 }, screen), { x: 0, y: 0, width: 1000, height: 100 }));
check(() => assert.equal(m.fitted(null, screen), null));
// The dimmed boxes and the hole make up the screen, once.
for (const hole of [area, null, { x: 0, y: 0, width: 1000, height: 600 }])
    check(() => {
        const sum = m.around(hole, screen).reduce((n, b) => n + b.width * b.height, 0);
        assert.equal(sum + (hole ? hole.width * hole.height : 0), 600000);
    });
check(() => same(m.inPicture(area, screen, { width: 1500, height: 900 }), { x: 150, y: 150, width: 300, height: 150 }));
check(() => same(m.inPicture({ x: 999, y: 599, width: 1, height: 1 }, screen, { width: 1250, height: 750 }), { x: 1249, y: 749, width: 1, height: 1 }));
// Two areas side by side leave no gap at a broken scale.
check(() => {
    const a = m.inPicture({ x: 0, y: 0, width: 333, height: 10 }, screen, { width: 1250, height: 750 });
    const b = m.inPicture({ x: 333, y: 0, width: 333, height: 10 }, screen, { width: 1250, height: 750 });
    assert.equal(a.x + a.width, b.x);
});

// A picture is asked for in whole numbers times the scale: a whole screen comes out exactly, the
// rest never bigger than what is there.
check(() => same(m.grabSize({ width: 1440, height: 900 }, 1.25), { ask: { width: 1152, height: 720 }, out: { width: 1440, height: 900 } }));
check(() => same(m.grabSize({ width: 401, height: 301 }, 1), { ask: { width: 401, height: 301 }, out: { width: 401, height: 301 } }));
check(() => same(m.grabSize({ width: 1, height: 1 }, 2).ask, { width: 1, height: 1 }));
check(() => same(m.grabSize({ width: 50, height: 60 }, undefined).out, { width: 50, height: 60 }));
check(() => {
    for (const ratio of [1, 1.2, 1.25, 4 / 3, 1.5, 1.6, 1.75, 2, 3])
        for (let n = 10; n < 700; n++) {
            const out = m.grabSize({ width: n, height: n }, ratio).out.width;
            assert.ok(out <= n && out > n - ratio - 0.5, `${n} at ${ratio}: ${out}`);
        }
});

// ---- windows
const win = (address, more) => ({ address, app: 'a', title: 't', workspace: { id: 1, name: '1' }, state: 'tiled', floating: false, pinned: false, x: 0, y: 0, width: 500, height: 600, ...more });
check(() => {
    const list = [win('0x1'), win('0x2', { floating: true, state: 'floating', x: 100, y: 100, width: 100, height: 100 }), win('0x3', { workspace: { id: 2, name: '2' } }),
        win('0x4', { workspace: { id: -99, name: 'special:x' }, x: 400, y: 0, width: 200, height: 200 }), win('0x5', { x: 1200 })];
    const at = { x: 0, y: 0, width: 1000, height: 600 };
    const seen = m.windowsOn(list, at, { id: 1, name: '1', special: '' });
    same(seen.map((w) => w.address), ['0x2', '0x1']);
    assert.equal(m.windowAt(seen, 150, 150).address, '0x2');
    assert.equal(m.windowAt(seen, 450, 50).address, '0x1');
    assert.equal(m.windowAt(seen, 900, 50), null);
    assert.equal(m.windowAt(m.windowsOn(list, at, { id: 1, name: '1', special: 'special:x' }), 450, 50).address, '0x4');
    // On a screen further right a window is counted from that screen's corner.
    assert.equal(m.windowsOn(list, { x: 1000, y: 0, width: 1000, height: 600 }, { id: 1, name: '1', special: '' })[0].x, 200);
});
check(() => same(m.shownWorkspaces('[{"name":"DP-1","focused":true,"activeWorkspace":{"id":3,"name":"3"},"specialWorkspace":{"id":0,"name":""}}]'),
    { 'DP-1': { id: 3, name: '3', special: '', focused: true } }));
check(() => same(m.shownWorkspaces(''), {}));

// ---- which recorder
const job = (more) => ({ what: 'area', screen: 'DP-1', address: '', area, cursor: true, mic: false, system: false, ...more });
check(() => assert.equal(m.recorderFor(job(), true), 'wf'));
check(() => assert.equal(m.recorderFor(job({ what: 'window' }), true), 'gsr'));
check(() => assert.equal(m.recorderFor(job({ cursor: false }), true), 'gsr'));
check(() => assert.equal(m.recorderFor(job({ mic: true, system: true }), true), 'gsr'));
check(() => assert.equal(m.recorderFor(job({ mic: true }), true), 'wf'));
check(() => assert.equal(m.recorderFor(job({ what: 'window' }), false), 'wf'));
check(() => assert.equal(m.missingWithoutGsr(job({ what: 'window', cursor: false, mic: true, system: true })).length, 3));
check(() => assert.equal(m.missingWithoutGsr(job()).length, 0));
check(() => assert.equal(m.gsrTarget(job({ what: 'window', address: '0x55ab' })), 'window:55ab'));
check(() => assert.equal(m.gsrTarget(job()), 'region:DP-1@100,100,200,100'));
check(() => assert.equal(m.gsrTarget(job({ what: 'screen' })), 'screen:DP-1'));
check(() => assert.equal(m.gsrSound(job({ mic: true, system: true })), 'default_output|default_input'));
check(() => assert.equal(m.geometry({ x: 5, y: 6, width: 101, height: 99 }, { x: 1920, y: 0 }), '1925,6 100x98'));

// ---- the commands, for real, with stand-ins for the programs
const home = fs.mkdtempSync(path.join(os.tmpdir(), 'capture-'));
try {
    const bin = path.join(home, 'bin');
    fs.mkdirSync(bin);
    const tool = (name, body) => fs.writeFileSync(path.join(bin, name), '#!/bin/bash\n' + body + '\n', { mode: 0o755 });
    tool('wf-recorder', 'printf "[%s]" "$@"');
    tool('pactl', 'echo sink');
    tool('ffmpeg', 'printf "%s\\n" "$@" > "$HOME/ffmpeg.args"; printf video > "${@: -1}"');
    const run = (command) => {
        const r = spawnSync(command[0], plain(command.slice(1)), { encoding: 'utf8', env: { PATH: bin + ':' + process.env.PATH, HOME: home, XDG_RUNTIME_DIR: path.join(home, 'run') } });
        return { code: r.status, out: r.stdout, err: r.stderr };
    };
    fs.mkdirSync(path.join(home, 'run'));
    const options = (more) => m.parseOptions(JSON.stringify(more));

    check(() => {
        const first = m.printedPath(run(m.photoPathCommand(options({}), false)).out);
        assert.match(first, /\/Pictures\/Screenshots\/screenshot-\d{8}-\d{6}\.png$/);
        // Two in one second: never over the first.
        const again = [];
        for (let i = 0; i < 3; i++) {
            const p = m.printedPath(run(m.photoPathCommand(options({}), false)).out);
            assert.ok(!fs.existsSync(p));
            fs.writeFileSync(p, 'x');
            again.push(p);
        }
        assert.equal(new Set(again).size, 3);
    });
    check(() => assert.ok(run(m.photoPathCommand(options({ place: 'desktop' }), false)).out.startsWith(home + '/Desktop/screenshot-')));
    check(() => assert.ok(run(m.photoPathCommand(options({ place: 'other', folder: '~/My "shots" $(x)' }), false)).out.startsWith(home + '/My "shots" $(x)/screenshot-')));
    check(() => assert.ok(run(m.photoPathCommand(options({ place: 'desktop' }), true)).out.startsWith(home + '/run/dynoshell-capture/')));
    check(() => assert.ok(run(m.photoPathCommand(options({ place: 'clipboard' }), false)).out.startsWith(home + '/run/dynoshell-capture/')));
    check(() => assert.notEqual(run(m.photoPathCommand(options({ place: 'other', folder: '/proc/nothing' }), false)).code, 0));

    check(() => {
        const r = run(m.wfCommand(options({}), job(), '', { x: 0, y: 0 }));
        assert.match(r.out, /^\S+\/Videos\/ScreenRecordings\/recording-[\d-]+\.mkv\n/);
        assert.match(r.out, /\[-g\]\[100,100 200x100\]/);
        assert.doesNotMatch(r.out, /audio|\[-o\]/);
    });
    check(() => assert.match(run(m.wfCommand(options({}), job({ what: 'screen', system: true }), '', { x: 0, y: 0 })).out, /\[-o\]\[DP-1\]\[-C\]\[aac\]\[--audio=sink\.monitor\]/));
    // Both, without gpu-screen-recorder: the microphone.
    check(() => assert.match(run(m.wfCommand(options({}), job({ mic: true, system: true }), 'mic 1', { x: 0, y: 0 })).out, /\[--audio=mic 1\]/));
    check(() => {
        const script = path.join(home, 'script.sh');
        fs.writeFileSync(script, 'printf "<%s>" "$@"');
        assert.match(run(m.gsrCommand(options({ place: 'documents' }), job({ what: 'window', address: '0xab', cursor: false, system: true }), script)).out,
            /Documents\/recording-[\d-]+\.mkv\n<window:ab><[^>]+\.mkv><default_output><no>$/);
    });
    // The real script refuses anything that is no target, before it starts anything.
    for (const target of ['window:xyz', 'window:12;id', 'screen:a b', 'region:DP-1@1,2,3', ''])
        check(() => assert.equal(run(['bash', path.join(__dirname, '../../scripts/record-window.sh'), target, '/tmp/x.mkv', '', 'yes']).code, 2, target));
    // Its answer to the portal's question.
    check(() => {
        const pick = (target, list) => spawnSync('bash', [path.join(__dirname, '../../scripts/record-window.sh'), '--pick'],
            { encoding: 'utf8', env: { PATH: process.env.PATH, DYNOSHELL_RECORD_TARGET: target, XDPH_WINDOW_SHARING_LIST: list } });
        const list = '11[HC>]kitty[HT>]a title[HE>]171[HA>]22[HC>]x[HT>]y[HE>]205[HA>]';
        assert.equal(pick('window:cd', list).stdout, '[SELECTION]/window:22\n');
        assert.equal(pick('window:ab', list).stdout, '[SELECTION]/window:11\n');
        assert.notEqual(pick('window:ff', list).status, 0);
        assert.equal(pick('region:DP-1@1,2,3,4', '').stdout, '[SELECTION]/region:DP-1@1,2,3,4\n');
    });

    const video = path.join(home, 'a video.mp4');
    fs.writeFileSync(video, 'original');
    check(() => {
        const cut = m.printedPath(run(m.trimCommand(video, 0, 3)).out);
        assert.equal(cut, path.join(home, 'a video-trimmed.mp4'));
        assert.match(fs.readFileSync(path.join(home, 'ffmpeg.args'), 'utf8'), /-c\ncopy/);
        assert.equal(fs.readFileSync(video, 'utf8'), 'original');
        assert.equal(m.printedPath(run(m.trimCommand(video, 1.5, 3)).out), path.join(home, 'a video-trimmed-2.mp4'));
        const args = fs.readFileSync(path.join(home, 'ffmpeg.args'), 'utf8');
        assert.match(args, /-ss\n1\.5\n/);
        assert.match(args, /-t\n1\.5\n/);
        assert.match(args, /libx264/);
    });
    check(() => {
        tool('ffmpeg', 'printf half > "${@: -1}"; exit 1');
        const before = fs.readdirSync(home).length;
        const r = run(m.trimCommand(video, 0, 3));
        assert.notEqual(r.code, 0);
        assert.equal(m.printedPath(r.out), '');
        assert.equal(fs.readdirSync(home).length, before, 'nothing half is left');
    });
} finally {
    fs.rmSync(home, { recursive: true, force: true });
}

check(() => assert.equal(m.uri('/a b/ü#1.png'), 'file:///a%20b/%C3%BC%231.png'));
check(() => assert.equal(m.copyCommand('/a.mp4')[2], 'text/uri-list'));
check(() => assert.equal(m.copyCommand('/a.png')[0], 'sh'));
check(() => assert.equal(m.folderOf('/a/b.png'), '/a'));
check(() => assert.equal(m.printedPath('noise\nrelative.png\n/a/b.png\n'), '/a/b.png'));
check(() => assert.equal(m.printedPath('/etc/passwd'), ''));
check(() => assert.equal(m.seconds('12.5\n'), 12.5));
check(() => assert.equal(m.seconds('N/A'), 0));
for (const [s, text] of [[0, '0:00.0'], [7.44, '0:07.4'], [59.96, '1:00.0'], [723, '12:03.0']])
    check(() => assert.equal(m.clock(s), text));

console.log(`capture: ${cases} cases passed.`);
