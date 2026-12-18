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

// Hyprland output
check(() => assert.equal(m.bindLine('spotlight', 'SUPER+space'), 'bind = SUPER, space, exec, qs ipc call island toggle spotlight'));
check(() => assert.equal(m.bindLine('dnd', 'SUPER+SHIFT+N'), 'bind = SUPER SHIFT, N, exec, qs ipc call toggles dnd'));
check(() => assert.equal(m.bindLine('bogus', 'SUPER+N'), ''));
check(() => assert.equal(m.confText({}).split('\n').filter(l => l.startsWith('bind')).length, 0));
check(() => assert.equal(m.confText({ close: 'SUPER+Escape' }).includes('bind = SUPER, Escape, exec, qs ipc call island close\n'), true));

// Live changes
check(() => assert.deepEqual(plain(m.liveCommands({}, { spotlight: 'SUPER+space' })),
    [['hyprctl', 'keyword', 'bind', 'SUPER,space,exec,qs ipc call island toggle spotlight']]));
check(() => assert.deepEqual(plain(m.liveCommands({ spotlight: 'SUPER+space' }, { spotlight: 'SUPER+SHIFT+S' })),
    [['hyprctl', 'keyword', 'unbind', 'SUPER,space'], ['hyprctl', 'keyword', 'bind', 'SUPER SHIFT,S,exec,qs ipc call island toggle spotlight']]));
check(() => assert.deepEqual(plain(m.liveCommands({ spotlight: 'SUPER+space' }, {})), [['hyprctl', 'keyword', 'unbind', 'SUPER,space']]));
check(() => assert.deepEqual(plain(m.liveCommands({ dnd: 'SUPER+N' }, { dnd: 'SUPER+N' })), []));

check(() => assert.deepEqual(plain(m.startupCommands({ dnd: 'SUPER+N' })),
    [['hyprctl', 'keyword', 'unbind', 'SUPER,N'], ['hyprctl', 'keyword', 'bind', 'SUPER,N,exec,qs ipc call toggles dnd']]));
check(() => assert.deepEqual(plain(m.startupCommands({})), []));

// Key capture (Qt key codes)
const META = 0x10000000, SHIFT = 0x02000000, CTRL = 0x04000000;
check(() => assert.equal(m.specFromQtKey(0x20, META), 'SUPER+space'));
check(() => assert.equal(m.specFromQtKey(0x43, META | SHIFT), 'SUPER+SHIFT+C'));
check(() => assert.equal(m.specFromQtKey(0x01000030, CTRL), 'CTRL+F1'));
check(() => assert.equal(m.specFromQtKey(0x43, 0), ''));          // a bare key is not a shortcut
check(() => assert.equal(m.specFromQtKey(0x01000020, META), '')); // Shift key alone
check(() => assert.equal(m.specFromQtKey(0x2c, META), 'SUPER+comma'));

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
