#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/Keybindings.js');
const routes = load('components/data/IpcRoutes.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// Normalisation
check(() => assert.equal(m.normalizeSpec('super+space'), 'SUPER+space'));
check(() => assert.equal(m.normalizeSpec('Alt + Shift + super + k'), 'SUPER+SHIFT+ALT+K'));
check(() => assert.equal(m.normalizeSpec('win+c'), 'SUPER+C'));
check(() => assert.equal(m.normalizeSpec('control+f5'), 'CTRL+F5'));
check(() => assert.equal(m.normalizeSpec('SUPER+XF86AudioPlay'), 'SUPER+XF86AudioPlay'));
check(() => assert.equal(m.normalizeSpec('SUPER+esc'), 'SUPER+Escape'));
for (const bad of ['', 'space', 'SUPER+', '+C', 'SUPER+SUPER+C', 'FOO+C', 'SUPER+ab', 'SUPER+F13', 'SUPER+;', 'SUPER+a,exec', 'SUPER+C; rm', undefined, null])
    check(() => assert.equal(m.normalizeSpec(bad), '', `normalizeSpec(${bad})`));

// Parse / serialise
check(() => assert.deepEqual(plain(m.parseBindings('{"spotlight":"super+space","nope":"SUPER+X","dnd":"junk"}')), { spotlight: 'SUPER+space' }));
check(() => assert.deepEqual(plain(m.parseBindings('garbage')), {}));
check(() => assert.deepEqual(plain(m.parseBindings('[1]')), {}));
check(() => assert.equal(m.serialize({ dnd: 'SUPER+N', spotlight: 'SUPER+space' }), '{"spotlight":"SUPER+space","dnd":"SUPER+N"}'));

// Editing
let r = m.setBinding('{}', 'spotlight', 'super+space');
check(() => assert.deepEqual(plain(r), { ok: true, text: '{"spotlight":"SUPER+space"}', error: '' }));
r = m.setBinding(r.text, 'dashboard', 'SUPER+SPACE');
check(() => assert.equal(r.ok, false));
check(() => assert.match(r.error, /already used by Spotlight/));
check(() => assert.equal(m.setBinding('{"dnd":"SUPER+N"}', 'dnd', '').text, '{}'));
check(() => assert.equal(m.setBinding('{}', 'dnd', 'oops').ok, false));
check(() => assert.equal(m.setBinding('{}', 'bogus', 'SUPER+N').ok, false));
check(() => assert.equal(m.setBinding('{"dnd":"SUPER+N"}', 'dnd', 'super+n').ok, true));   // same action, same key is not a clash
check(() => assert.deepEqual(plain(m.parseBindings(m.suggested())), { spotlight: 'SUPER+space', 'control-centre': 'SUPER+C', dashboard: 'SUPER+D', input: 'SUPER+period' }));

// Shell quoting and the qs selector
const pre = ['qs', '-c', 'dynoshell'];
check(() => assert.equal(m.shellQuote('island'), 'island'));
check(() => assert.equal(m.shellQuote('/home/u/.config/x'), '/home/u/.config/x'));
check(() => assert.equal(m.shellQuote('/home/u/my shell'), "'/home/u/my shell'"));
check(() => assert.equal(m.shellQuote("it's"), "'it'\\''s'"));
check(() => assert.equal(m.shellQuote('a;rm -rf ~'), "'a;rm -rf ~'"));
check(() => assert.equal(m.shellQuote('$(x)'), "'$(x)'"));
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/.config/quickshell/dynoshell/shell.qml', '/home/u/.config')), ['qs', '-c', 'dynoshell']));
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/.config/quickshell/other/shell.qml', '/home/u/.config')), ['qs', '-c', 'other']));
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/src/dynoshell/shell.qml', '/home/u/.config')), ['qs', '-p', '/home/u/src/dynoshell']));
check(() => assert.deepEqual(plain(m.ipcPrefix('/home/u/.config/quickshell/shell.qml', '/home/u/.config')), ['qs', '-p', '/home/u/.config/quickshell']));   // the "default" config itself
check(() => assert.deepEqual(plain(m.ipcPrefix('/x/y z/shell.qml', '')), ['qs', '-p', '/x/y z']));
check(() => assert.equal(m.ipcCommandLine('dnd', pre), 'qs -c dynoshell ipc call toggles dnd'));
check(() => assert.equal(m.ipcCommandLine('dnd', ['qs', '-p', '/x/y z']), "qs -p '/x/y z' ipc call toggles dnd"));
check(() => assert.equal(m.ipcCommandLine('bogus', pre), ''));

// Lua output
check(() => assert.equal(m.luaString('plain'), '"plain"'));
check(() => assert.equal(m.luaString('a"b'), '"a\\"b"'));
check(() => assert.equal(m.luaString('a\\b'), '"a\\\\b"'));
check(() => assert.equal(m.luaString('l1\nl2\r'), '"l1\\nl2\\r"'));
check(() => assert.equal(m.luaString('x\u0001y'), '"x\\001y"'));
check(() => assert.equal(m.luaString('q]]--[['), '"q]]--[["'));
check(() => assert.equal(m.bindLua('spotlight', 'SUPER+space', pre), 'hl.bind("SUPER + space", hl.dsp.exec_cmd("qs -c dynoshell ipc call island toggle spotlight"))'));
check(() => assert.equal(m.bindLua('dnd', 'SUPER+SHIFT+N', pre), 'hl.bind("SUPER + SHIFT + N", hl.dsp.exec_cmd("qs -c dynoshell ipc call toggles dnd"))'));
// A path with quotes and spaces is escaped for the shell first, then for Lua.
check(() => assert.equal(m.bindLua('close', 'SUPER+Escape', ['qs', '-p', '/a "b"/c']), 'hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -p \'/a \\"b\\"/c\' ipc call island close"))'));
check(() => assert.equal(m.bindLua('bogus', 'SUPER+N', pre), ''));
check(() => assert.equal(m.unbindLua('SUPER+space'), 'hl.unbind("SUPER + space")'));
check(() => assert.equal(m.confText({}, pre).split('\n').filter(l => l.startsWith('hl.')).length, 0));
check(() => assert.equal(m.confText({ close: 'SUPER+Escape' }, pre).includes('hl.bind("SUPER + Escape", hl.dsp.exec_cmd("qs -c dynoshell ipc call island close"))\n'), true));
check(() => assert.equal(m.confText({ dnd: 'SUPER+N' }, pre).startsWith('-- Generated by DynoShell'), true));

// Live changes: add, replace, remove, no-op
const ev = (lua) => ['hyprctl', 'eval', lua];
// The new key is unbound before it is bound (keybinds.lua may already have bound it: a second bind would fire twice).
check(() => assert.deepEqual(plain(m.liveCommands({}, { spotlight: 'SUPER+space' }, pre)),
    [ev('hl.unbind("SUPER + space")'), ev(m.bindLua('spotlight', 'SUPER+space', pre))]));
check(() => assert.deepEqual(plain(m.liveCommands({ spotlight: 'SUPER+space' }, { spotlight: 'SUPER+SHIFT+S' }, pre)),
    [ev('hl.unbind("SUPER + space")'), ev('hl.unbind("SUPER + SHIFT + S")'), ev(m.bindLua('spotlight', 'SUPER+SHIFT+S', pre))]));
check(() => assert.deepEqual(plain(m.liveCommands({ spotlight: 'SUPER+space' }, {}, pre)), [ev('hl.unbind("SUPER + space")')]));
check(() => assert.deepEqual(plain(m.liveCommands({ dnd: 'SUPER+N' }, { dnd: 'SUPER+N' }, pre)), []));
// Swapping two shortcuts between actions: both old keys are unbound before any bind of the same key
check(() => {
    const cmds = plain(m.liveCommands({ dnd: 'SUPER+N', caffeine: 'SUPER+M' }, { dnd: 'SUPER+M', caffeine: 'SUPER+N' }, pre));
    assert.equal(cmds.length, 4);   // each key is unbound once, even though two actions use it
    assert.deepEqual(cmds.map(c => c[2].startsWith('hl.unbind')), [true, true, false, false]);   // unbinds first
});
// No key is unbound twice
check(() => {
    const cmds = plain(m.liveCommands({}, { dnd: 'SUPER+N', caffeine: 'SUPER+M' }, pre)).map(c => c[2]).filter(c => c.startsWith('hl.unbind'));
    assert.equal(new Set(cmds).size, cmds.length);
});
check(() => assert.deepEqual(plain(m.startupCommands({ dnd: 'SUPER+N' }, pre)), [ev('hl.unbind("SUPER + N")'), ev(m.bindLua('dnd', 'SUPER+N', pre))]));
check(() => assert.deepEqual(plain(m.startupCommands({}, pre)), []));

// Full re-apply: unwanted shortcuts that were bound earlier in the session are unbound too
check(() => assert.deepEqual(plain(m.resyncCommands({ 'SUPER+N': true, 'SUPER+M': true }, { dnd: 'SUPER+N' }, pre)),
    [ev('hl.unbind("SUPER + M")'), ev('hl.unbind("SUPER + N")'), ev(m.bindLua('dnd', 'SUPER+N', pre))]));
check(() => assert.deepEqual(plain(m.resyncCommands({ 'SUPER+N': true }, {}, pre)), [ev('hl.unbind("SUPER + N")')]));
check(() => assert.deepEqual(plain(m.resyncCommands({}, {}, pre)), []));
check(() => assert.deepEqual(plain(m.resyncCommands(undefined, { dnd: 'SUPER+N' }, pre)), plain(m.startupCommands({ dnd: 'SUPER+N' }, pre))));
check(() => assert.deepEqual(plain(m.specSet({ dnd: 'SUPER+N', caffeine: 'SUPER+M' })), { 'SUPER+N': true, 'SUPER+M': true }));

// hyprctl reports failure in its output, not always in the exit code
check(() => assert.equal(m.evalSucceeded(0, 'ok\n'), true));
check(() => assert.equal(m.evalSucceeded(0, 'OK'), true));
check(() => assert.equal(m.evalSucceeded(0, 'error: attempt to call a nil value'), false));
check(() => assert.equal(m.evalSucceeded(0, ''), false));
check(() => assert.equal(m.evalSucceeded(1, 'ok'), false));

// Keyboard layouts
check(() => assert.equal(m.layoutLua('us,de'), 'hl.config({ input = { kb_layout = "us,de" } })'));
check(() => assert.equal(m.layoutLua('us"x'), 'hl.config({ input = { kb_layout = "us\\"x" } })'));
check(() => assert.equal(m.layoutFileText('us').trim().split('\n').pop(), 'hl.config({ input = { kb_layout = "us" } })'));

// Key capture (Qt key codes)
const META = 0x10000000, SHIFT = 0x02000000, CTRL = 0x04000000;
check(() => assert.equal(m.specFromQtKey(0x20, META), 'SUPER+space'));
check(() => assert.equal(m.specFromQtKey(0x43, META | SHIFT), 'SUPER+SHIFT+C'));
check(() => assert.equal(m.specFromQtKey(0x01000030, CTRL), 'CTRL+F1'));
check(() => assert.equal(m.specFromQtKey(0x43, 0), ''));          // a bare key is not a shortcut
check(() => assert.equal(m.specFromQtKey(0x01000020, META), '')); // Shift key alone
check(() => assert.equal(m.specFromQtKey(0x2c, META), 'SUPER+comma'));

check(() => assert.equal(m.specFromQtKey(0x01000000, META), 'SUPER+Escape'));
check(() => assert.equal(m.specFromQtKey(0x01000016, META), 'SUPER+Prior'));     // Page Up
check(() => assert.equal(m.normalizeSpec('SUPER+Prior'), 'SUPER+Prior'));       // and the stored form is valid again
check(() => assert.equal(m.specFromQtKey(0x01000017, CTRL), 'CTRL+Next'));
check(() => assert.equal(m.specFromQtKey(0x01000007, META), 'SUPER+Delete'));
check(() => assert.equal(m.specFromQtKey(0x01000002, META | SHIFT), 'SUPER+SHIFT+Tab'));   // Shift+Tab arrives as Backtab
// SHIFT+digit arrives as a symbol; the key itself is bound
check(() => assert.equal(m.specFromQtKey(0x21, META | SHIFT), 'SUPER+SHIFT+1'));   // "!"
check(() => assert.equal(m.specFromQtKey(0x29, META | SHIFT), 'SUPER+SHIFT+0'));   // ")"
check(() => assert.equal(m.specFromQtKey(0x3c, META | SHIFT), 'SUPER+SHIFT+comma'));   // "<"
check(() => assert.equal(m.specFromQtKey(0x21, META), ''));                          // "!" without Shift is not a known key
check(() => assert.equal(m.specFromQtKey(0x7e, META | SHIFT), 'SUPER+SHIFT+grave'));

// A shortcut needs SUPER, CTRL or ALT (SHIFT alone would take capital letters from every program)
check(() => assert.equal(m.setBinding('{}', 'dnd', 'SHIFT+A').ok, false));
check(() => assert.match(m.setBinding('{}', 'dnd', 'SHIFT+A').error, /SUPER, CTRL or ALT/));
check(() => assert.equal(m.setBinding('{}', 'dnd', 'ALT+SHIFT+A').ok, true));
check(() => assert.equal(m.setBinding('{}', 'dnd', 'CTRL+F5').ok, true));
// ...but a shortcut already stored without one stays valid (old settings files)
check(() => assert.deepEqual(plain(m.parseBindings('{"dnd":"SHIFT+A"}')), { dnd: 'SHIFT+A' }));
check(() => assert.equal(m.hasCommandModifier('SUPER+SHIFT+A'), true));
check(() => assert.equal(m.hasCommandModifier('SHIFT+F5'), false));

// "Use suggested" keeps what the user set for actions that have no suggestion
check(() => {
    const r = plain(m.applySuggested(JSON.stringify({ calendar: 'SUPER+K', spotlight: 'CTRL+space' })));
    assert.deepEqual(plain(m.parseBindings(r.text)), { spotlight: 'SUPER+space', 'control-centre': 'SUPER+C', dashboard: 'SUPER+D', input: 'SUPER+period', calendar: 'SUPER+K' });
    assert.deepEqual(r.skipped, []);
});
check(() => assert.deepEqual(plain(m.parseBindings(m.applySuggested('{}').text)), plain(m.parseBindings(m.suggested()))));
// A kept shortcut that blocks a suggestion wins; the suggestion is reported, not forced
check(() => {
    const r = plain(m.applySuggested(JSON.stringify({ weather: 'SUPER+C' })));
    assert.deepEqual(r.skipped, ['Control Centre']);
    assert.equal(plain(m.parseBindings(r.text)).weather, 'SUPER+C');
    assert.equal(plain(m.parseBindings(r.text))['control-centre'], undefined);
});
// Never loses an action's own shortcut when its suggestion cannot be used
check(() => {
    const r = plain(m.applySuggested(JSON.stringify({ weather: 'SUPER+C', 'control-centre': 'ALT+C' })));
    assert.equal(plain(m.parseBindings(r.text))['control-centre'], 'ALT+C');
});
check(() => assert.deepEqual(plain(m.parseBindings(m.applySuggested('not json').text)), plain(m.parseBindings(m.suggested()))));

// Consistency with the shell: every action must have an IPC target in shell.qml.
const shell = fs.readFileSync(path.join(__dirname, '../../shell.qml'), 'utf8');
const popupNames = plain(routes.names());
for (const id of plain(m.actionIds())) {
    const [target, fn, arg] = plain(m.action(id).ipc);
    check(() => assert.ok(shell.includes(`target: "${target}"`), `no IpcHandler "${target}"`));
    check(() => assert.match(shell, new RegExp(`function ${fn}\\(`), `no IPC function ${fn}`));
    if (fn === 'toggle' && target === 'island')
        check(() => assert.ok(popupNames.includes(arg), `unknown popup ${arg}`));
}
// Unique ids, unique suggestions.
check(() => assert.equal(new Set(plain(m.actionIds())).size, m.actionIds().length));
const sugg = Object.values(plain(m.parseBindings(m.suggested())));
check(() => assert.equal(new Set(sugg).size, sugg.length));

console.log(`Keybindings tests passed (${cases} cases).`);
