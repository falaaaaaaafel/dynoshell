#!/usr/bin/env node
'use strict';

// ClipboardItems.js: what the lines of the history are, and the shell commands,
// run for real with fake `cliphist` and `wl-copy` programs.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const os = require('node:os');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const load = require('./_load.cjs');

const m = load('components/data/ClipboardItems.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'clip-items-'));
const bin = path.join(dir, 'bin');
const clipboard = path.join(dir, 'clipboard');
fs.mkdirSync(bin);
const program = (name, body) => fs.writeFileSync(path.join(bin, name), '#!/bin/sh\n' + body + '\n', { mode: 0o755 });
// Entry 7 holds two lines, entry 8 is empty, all others are gone.
program('cliphist', `case "$2" in 7) printf 'one\\ntwo\\n' ;; 8) ;; *) echo "id $2 not found" >&2; exit 1 ;; esac`);
program('wl-copy', `echo "$*" > "${dir}/args"; cat > "${clipboard}"`);
function run(command) {
    fs.writeFileSync(clipboard, 'BEFORE');
    const r = spawnSync(command[0], command.slice(1), { env: { PATH: bin + ':/usr/bin:/bin', XDG_RUNTIME_DIR: dir }, encoding: 'utf8' });
    return { status: r.status, stdout: r.stdout, clipboard: fs.readFileSync(clipboard, 'utf8') };
}
const args = () => fs.readFileSync(path.join(dir, 'args'), 'utf8').trim();

try {
    // ---- the list
    const list = m.parseList([
        '9\thello world', '8\t[[ binary data 1 MiB png 1920x1080 ]]', '7\tfile:///home/me/My%20file.txt file:///home/me/b',
        '6\timage/jpeg\tholiday', '5\tunknown\told text', '4\ta\tb', 'noise', 'x\ty', ''].join('\n'), false);
    check(() => assert.deepEqual(plain(list.map((i) => [i.id, i.kind, i.title])), [
        ['9', 'text', 'hello world'], ['8', 'image', 'PNG, 1920 x 1080'], ['7', 'files', 'My file.txt'],
        ['6', 'image', 'holiday'], ['5', 'text', 'old text'], ['4', 'text', 'a\tb']]));
    check(() => assert.equal(list[1].mime, 'image/png'));
    check(() => assert.equal(list[1].subtitle, 'Image, 1 MiB'));
    check(() => assert.ok(list[2].search.includes('my file.txt')));
    check(() => assert.equal(m.item('1', '', '[[ binary data 9 KiB jpg 10x20 ]]').mime, 'image/jpeg'));
    check(() => assert.equal(m.item('1', '', '[[ binary data 9 KiB ]]').kind, 'text'));
    check(() => assert.equal(m.item('1', '', 'see file:///x').kind, 'text'));
    check(() => assert.equal(m.item('1', '', '').title, 'Clipboard item'));

    check(() => assert.equal(m.item('1', '', 'file:///home/me/a/long/pa…').title, 'File'));

    // ---- an entry whose id has changed
    const text = m.item('1', '', 'same'), picture = m.item('2', '', '[[ binary data 1 MiB png 1x1 ]]');
    check(() => assert.equal(m.successor([m.item('5', '', 'same'), picture], text).id, '5'));
    check(() => assert.equal(m.successor([m.item('5', '', 'other')], text), null));
    check(() => assert.equal(m.successor([m.item('5', '', picture.preview), m.item('6', '', picture.preview)], picture), null));

    // ---- copying: a missing or empty entry leaves the clipboard as it was
    check(() => assert.deepEqual(run(m.copyEntry(m.item('7', '', 'one two'))), { status: 0, stdout: '', clipboard: 'one\ntwo\n' }));
    check(() => assert.equal(args(), '--type text/plain'));
    check(() => assert.deepEqual(run(m.copyEntry(m.item('99', '', 'gone'))), { status: 3, stdout: '', clipboard: 'BEFORE' }));
    check(() => assert.deepEqual(run(m.copyEntry(m.item('8', '', 'empty'))), { status: 3, stdout: '', clipboard: 'BEFORE' }));
    check(() => assert.equal(fs.readdirSync(dir).filter((f) => f.startsWith('dynoshell-clip.')).length, 0));
    check(() => { run(m.copyEntry(m.item('7', '', '[[ binary data 1 MiB png 1x1 ]]'))); assert.equal(args(), '--type image/png'); });
    check(() => assert.equal(run(m.copyText('100% $HOME `x`')).clipboard, '100% $HOME `x`'));

    // ---- files
    const here = path.join(dir, "it's here"), folder = path.join(dir, 'a folder');
    fs.writeFileSync(here, ''); fs.mkdirSync(folder);
    const uris = m.parseUris(`copy\nfile://${encodeURI(here)}\r\nfile://${encodeURI(folder)}\r\nfile:///gone.png\r\n`);
    check(() => assert.equal(uris.length, 3));
    const files = m.parseFiles(uris, run(m.lookAtFiles(uris)).stdout);
    check(() => assert.deepEqual(plain(files.map((f) => [f.name, f.folder, f.there, f.picture])),
        [["it's here", false, true, false], ['a folder', true, true, false], ['gone.png', false, false, false]]));
    check(() => assert.equal(m.filesTitle(files), "it's here and 2 more"));
    check(() => assert.equal(m.filesSubtitle(files, dir), '1 of 3 not found - ~'));
    check(() => assert.equal(m.filesSubtitle([files[1]], ''), 'Folder - ' + dir));
    check(() => assert.equal(m.filesSubtitle([files[2]], ''), 'Not found - /'));
    check(() => assert.equal(run(m.copyFiles(files.slice(0, 2))).clipboard, uris.slice(0, 2).join('\r\n') + '\r\n'));
    check(() => {
        const words = run(m.copyPaths(files.slice(0, 2))).clipboard;
        assert.equal(spawnSync('sh', ['-c', `printf '%s\\n' ${words}`], { encoding: 'utf8' }).stdout, here + '\n' + folder + '\n');
        assert.ok(args().includes('--sensitive'));
    });
    check(() => assert.equal(m.uriToPath('file:///a%ZZ'), '/a%ZZ'));
    check(() => assert.equal(m.uriToPath('https://x/y'), ''));

    // ---- pictures of the rows
    check(() => {
        const file = run(m.pictureFile('7')).stdout;
        assert.equal(fs.readFileSync(file, 'utf8'), 'one\ntwo\n');
        assert.equal(fs.statSync(file).mode & 0o077, 0);
        assert.equal(run(m.pictureFile('99')).stdout, '');
        run(m.dropPictures());
        assert.equal(fs.existsSync(path.dirname(file)), false);
    });

    // ---- pasting
    for (const name of ['Alacritty', 'kitty', 'com.mitchellh.ghostty', 'org.gnome.Ptyxis', 'org.kde.konsole'])
        check(() => assert.equal(m.isTerminal(name, ''), true, name));
    for (const name of ['org.mozilla.firefox', 'code', '', undefined])
        check(() => assert.equal(m.isTerminal(name, ''), false));
    check(() => assert.equal(m.isTerminal('my-term', '/usr/bin/my-term'), true));
    check(() => assert.equal(m.target('{}', ''), null));
    check(() => assert.equal(m.target('Invalid', ''), null));
    check(() => assert.equal(m.target('{"address":"0x1\\" })) os.exit()","class":"x"}', ''), null));
    const term = m.target('{"address":"0x12ab","class":"Alacritty"}', ''), app = m.target('{"address":"0x12ab","class":"firefox"}', '');
    check(() => assert.ok(m.pasteLua(term, 'text').includes('mods = "CTRL SHIFT", key = "V", window = "address:0x12ab"')));
    check(() => assert.ok(m.pasteLua(term, 'image').includes('mods = "CTRL",')));
    check(() => assert.ok(m.pasteLua(app, 'text').includes('mods = "CTRL",')));
} finally {
    fs.rmSync(dir, { recursive: true, force: true });
}

console.log(`ClipboardItems tests passed (${cases} cases).`);
