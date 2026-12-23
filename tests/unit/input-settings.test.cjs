#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/InputSettings.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// ---- the table ------------------------------------------------------------
check(() => assert.equal(new Set(m.keys()).size, m.keys().length, 'keys are unique'));
// R70: a gap and an offset are one Hyprland value with several rows (`part`).
const whole = m.OPTIONS.filter(o => o.part === undefined);
check(() => assert.equal(new Set(whole.map(o => o.path.join('.'))).size, whole.length, 'Lua paths are unique'));
for (const o of m.OPTIONS) {
    // R52: gesture fine-tuning and cursor options live in their own Hyprland sections.
    // R53: window options (Settings > Windows) in general, decoration, dwindle, master and misc.
    check(() => assert.ok(['input', 'gestures', 'cursor', 'general', 'decoration', 'dwindle', 'master', 'misc',
        'scrolling', 'layout', 'group', 'binds', 'animations'].includes(o.path[0]), `${o.key}: section`));
    // Hyprland writes a dash where the Lua name has an underscore (`tap-to-click` / `tap_to_click`).
    check(() => assert.equal(o.hypr.replace(/-/g, '_').replace(/\./g, ':'), o.path.join(':'), `${o.key}: hypr name matches the Lua path`));
    check(() => assert.ok(['bool', 'int', 'real', 'choice', 'text', 'colour', 'colours'].includes(o.type)));
    // The default is itself a valid value (a colour that follows another one has none of its own).
    if (o.follows === undefined || o.def !== '')
        check(() => assert.deepEqual(plain(m.withValue({}, o.key, o.def)[o.key]), plain(o.def), `${o.key}: default is valid`));
    if (o.type === 'int' || o.type === 'real')
        check(() => assert.ok(o.min < o.max && o.def >= o.min && o.def <= o.max, `${o.key}: range`));
}
for (const g of m.KB_GROUPS) {
    check(() => assert.ok(Object.keys(g.choices).includes(g.def), `${g.key}: default is a choice`));
    for (const token of Object.values(g.choices))
        check(() => assert.ok(token === '' || token.startsWith(g.prefix), `${g.key}: ${token} has the group prefix`));
}

// ---- parse ----------------------------------------------------------------
check(() => assert.deepEqual(plain(m.parse('{}')), {}));
check(() => assert.deepEqual(plain(m.parse('')), {}));
check(() => assert.deepEqual(plain(m.parse(undefined)), {}));
check(() => assert.deepEqual(plain(m.parse(null)), {}));
check(() => assert.deepEqual(plain(m.parse('not json')), {}));
check(() => assert.deepEqual(plain(m.parse('[1,2]')), {}));
check(() => assert.deepEqual(plain(m.parse('5')), {}));
check(() => assert.deepEqual(plain(m.parse('{"repeatRate":30,"numlock":true}')), { repeatRate: 30, numlock: true }));
// Out-of-range numbers are clamped, wrong types and unknown keys dropped.
check(() => assert.deepEqual(plain(m.parse('{"repeatRate":9999}')), { repeatRate: 100 }));
check(() => assert.deepEqual(plain(m.parse('{"repeatRate":-4}')), { repeatRate: 1 }));
check(() => assert.deepEqual(plain(m.parse('{"repeatRate":30.6}')), { repeatRate: 31 }));
check(() => assert.deepEqual(plain(m.parse('{"repeatRate":"30"}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"numlock":1}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"mouseAcceleration":"turbo"}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"mouseAcceleration":"flat"}')), { mouseAcceleration: 'flat' }));
check(() => assert.deepEqual(plain(m.parse('{"mouseSpeed":0.12345}')), { mouseSpeed: 0.123 }));
check(() => assert.deepEqual(plain(m.parse('{"mouseSpeed":5}')), { mouseSpeed: 1 }));
check(() => assert.deepEqual(plain(m.parse('{"capsLock":"escape"}')), { capsLock: 'escape' }));
check(() => assert.deepEqual(plain(m.parse('{"capsLock":"caps:escape"}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"bogus":1,"repeatRate":30}')), { repeatRate: 30 }));
check(() => assert.deepEqual(plain(m.parse('{"__proto__":{"repeatRate":1}}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"constructor":1,"toString":2}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"repeatRate":NaN}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"a":"' + 'x'.repeat(5000) + '"}')), {}));

// ---- serialize / withValue ------------------------------------------------
check(() => assert.equal(m.serialize({ numlock: true, repeatRate: 30 }), '{"repeatRate":30,"numlock":true}'));
check(() => assert.equal(m.serialize({}), '{}'));
check(() => assert.equal(m.serialize(undefined), '{}'));
check(() => assert.equal(m.serialize({ nonsense: 1 }), '{}'));
check(() => assert.deepEqual(plain(m.parse(m.serialize({ repeatRate: 40, capsLock: 'ctrl', mouseSpeed: -0.5 }))), { repeatRate: 40, capsLock: 'ctrl', mouseSpeed: -0.5 }));

check(() => assert.deepEqual(plain(m.withValue({}, 'repeatRate', 40)), { repeatRate: 40 }));
check(() => assert.deepEqual(plain(m.withValue({ repeatRate: 40 }, 'numlock', true)), { repeatRate: 40, numlock: true }));
check(() => assert.deepEqual(plain(m.withValue({ repeatRate: 40 }, 'repeatRate', 'fast')), { repeatRate: 40 }));
check(() => assert.deepEqual(plain(m.withValue({}, 'unknown', 1)), {}));
check(() => assert.deepEqual(plain(m.withValue({}, 'repeatRate', 5000)), { repeatRate: 100 }));
check(() => assert.deepEqual(plain(m.withValue({}, 'capsLock', 'off')), { capsLock: 'off' }));
check(() => assert.deepEqual(plain(m.withValue({}, 'capsLock', 'nope')), {}));
check(() => assert.deepEqual(plain(m.withValue(undefined, 'numlock', true)), { numlock: true }));
check(() => { const a = { numlock: true }; m.withValue(a, 'repeatRate', 30); assert.deepEqual(plain(a), { numlock: true }); });
check(() => assert.deepEqual(plain(m.withoutValue({ repeatRate: 40, numlock: true }, 'repeatRate')), { numlock: true }));
check(() => assert.equal(m.count({ a: 1, b: 2 }), 2));
check(() => assert.equal(m.count(undefined), 0));

// ---- XKB options ----------------------------------------------------------
check(() => assert.equal(m.kbOptions('', {}), null));
// R53: while Hyprland's own kb_options are unknown (not read yet), a Caps
// Lock choice must not overwrite them: kb_options is left alone.
check(() => assert.equal(m.kbOptions(null, { capsLock: 'escape' }), null));
check(() => assert.equal(m.configLua({ capsLock: 'escape', repeatRate: 30 }, null), 'hl.config({ input = { repeat_rate = 30 } })'));
check(() => assert.equal(m.kbOptions('ctrl:nocaps', { repeatRate: 30 }), null));
check(() => assert.equal(m.kbOptions('', { capsLock: 'escape' }), 'caps:escape'));
check(() => assert.equal(m.kbOptions('ctrl:swap_lalt_lctl', { capsLock: 'escape' }), 'ctrl:swap_lalt_lctl,caps:escape'));
// A group the person chose replaces its old token...
check(() => assert.equal(m.kbOptions('caps:escape', { capsLock: 'off' }), 'caps:none'));
// ..."normal" removes it...
check(() => assert.equal(m.kbOptions('caps:escape,compose:ralt', { capsLock: 'normal' }), 'compose:ralt'));
// ...and a group never chosen is left alone.
check(() => assert.equal(m.kbOptions('caps:escape,grp:alt_shift_toggle', { composeKey: 'menu' }), 'caps:escape,grp:alt_shift_toggle,compose:menu'));
check(() => assert.equal(m.kbOptions('caps:escape', { capsLock: 'normal' }), ''));
// R53: more remapping choices.
check(() => assert.equal(m.kbOptions('', { capsLock: 'swapescape' }), 'caps:swapescape'));
check(() => assert.equal(m.kbOptions('caps:escape', { capsLock: 'backspace' }), 'caps:backspace'));
check(() => assert.equal(m.kbOptions('grp:alt_shift_toggle', { altWinKeys: 'swap' }), 'grp:alt_shift_toggle,altwin:swap_alt_win'));
check(() => assert.equal(m.kbOptions('altwin:swap_alt_win', { altWinKeys: 'ctrlwin' }), 'altwin:ctrl_win'));
check(() => assert.equal(m.kbOptions('altwin:swap_alt_win', { altWinKeys: 'normal' }), ''));
check(() => assert.equal(m.kbOptions('altwin:menu', { altWinKeys: 'swap' }), 'altwin:menu,altwin:swap_alt_win'));
check(() => assert.equal(m.kbOptions('ctrl:nocaps', { ctrlKeys: 'swapalt' }), 'ctrl:nocaps,ctrl:swap_lalt_lctl'));
check(() => assert.equal(m.kbOptions('ctrl:swapcaps,caps:escape', { ctrlKeys: 'normal' }), 'caps:escape'));
check(() => assert.equal(m.kbOptions('ctrl:swap_lalt_lctl', { capsLock: 'escape' }), 'ctrl:swap_lalt_lctl,caps:escape'));
check(() => assert.equal(m.groupChoice(m.groupFor('ctrlKeys'), 'ctrl:nocaps,ctrl:swapcaps'), 'swapcaps'));
check(() => assert.equal(m.groupChoice(m.groupFor('altWinKeys'), 'caps:escape'), 'normal'));
check(() => assert.equal(m.groupChoice(m.groupFor('capsLock'), 'caps:swapescape'), 'swapescape'));
check(() => assert.equal(m.cleanGroup(m.groupFor('ctrlKeys'), 'swapcaps'), 'swapcaps'));
check(() => assert.equal(m.cleanGroup(m.groupFor('ctrlKeys'), 'nocaps'), undefined));
check(() => assert.ok(m.keys().indexOf('altWinKeys') >= 0 && m.keys().indexOf('ctrlKeys') >= 0));
check(() => assert.equal(m.kbOptions(' caps:escape , x:y ', { capsLock: 'ctrl' }), 'x:y,caps:ctrl_modifier'));
// Idempotent: applying the result again changes nothing.
check(() => { const v = { capsLock: 'ctrl', layoutSwitch: 'altshift' }; const once = m.kbOptions('a:b', v); assert.equal(m.kbOptions(once, v), once); });
check(() => assert.equal(m.kbOptions(undefined, { capsLock: 'escape' }), 'caps:escape'));

const caps = m.KB_GROUPS.find(g => g.key === 'capsLock');
check(() => assert.equal(m.groupChoice(caps, ''), 'normal'));
check(() => assert.equal(m.groupChoice(caps, 'caps:escape'), 'escape'));
check(() => assert.equal(m.groupChoice(caps, 'x:y,caps:none'), 'off'));
check(() => assert.equal(m.groupChoice(caps, 'caps:something_else'), 'normal'));
check(() => assert.equal(m.groupChoice(caps, undefined), 'normal'));

// ---- Lua ------------------------------------------------------------------
check(() => assert.equal(m.configLua({}, ''), ''));
check(() => assert.equal(m.configLua(undefined, ''), ''));
check(() => assert.equal(m.configLua({ repeatRate: 30 }, ''), 'hl.config({ input = { repeat_rate = 30 } })'));
check(() => assert.equal(m.configLua({ numlock: true, repeatDelay: 300 }, ''), 'hl.config({ input = { numlock_by_default = true, repeat_delay = 300 } })'));
check(() => assert.equal(m.configLua({ touchpadTapToClick: false }, ''), 'hl.config({ input = { touchpad = { tap_to_click = false } } })'));
check(() => assert.equal(
    m.configLua({ mouseAcceleration: 'flat', touchpadNaturalScroll: true, mouseSpeed: -0.25 }, ''),
    'hl.config({ input = { accel_profile = "flat", sensitivity = -0.25, touchpad = { natural_scroll = true } } })'));
check(() => assert.equal(m.configLua({ capsLock: 'escape' }, 'x:y'), 'hl.config({ input = { kb_options = "x:y,caps:escape" } })'));
check(() => assert.equal(m.configLua({ capsLock: 'normal' }, 'caps:escape'), 'hl.config({ input = { kb_options = "" } })'));
// Same input, same output, whatever order the values were set in.
check(() => assert.equal(m.configLua({ numlock: true, repeatRate: 30 }, ''), m.configLua({ repeatRate: 30, numlock: true }, '')));
// Quoting: a hostile option string cannot break out of the Lua string.
check(() => assert.equal(m.luaString('a"b\\c\nd'), '"a\\"b\\\\c\\nd"'));
check(() => assert.equal(m.configLua({ capsLock: 'escape' }, 'x"]]) os.exit() --'), 'hl.config({ input = { kb_options = "x\\"]]) os.exit() --,caps:escape" } })'));

check(() => {
    const text = m.fileText({}, '');
    assert.ok(text.endsWith('-- (nothing changed yet)\n'));
    assert.ok(!text.includes('hl.config'));
});
check(() => {
    const lines = m.fileText({ repeatRate: 30 }, '').trim().split('\n');
    assert.equal(lines.length, 4);
    assert.equal(lines[3], 'hl.config({ input = { repeat_rate = 30 } })');
    assert.ok(lines[0].startsWith('-- Generated by DynoShell'));
});

// ---- reading Hyprland -----------------------------------------------------
check(() => assert.equal(m.parseGetOption('{"option":"input:repeat_rate","int":25,"set":false}'), 25));
check(() => assert.equal(m.parseGetOption('{"option":"input:sensitivity","float":0.5}'), 0.5));
check(() => assert.equal(m.parseGetOption('{"option":"input:kb_options","str":"caps:escape"}'), 'caps:escape'));
check(() => assert.equal(m.parseGetOption('{"option":"x","custom":"abc"}'), 'abc'));
check(() => assert.equal(m.parseGetOption('{"option":"x"}'), undefined));
// R70: Hyprland answers a switch with "bool" (checked on 0.57.2; the same in 0.55 and 0.56).
check(() => assert.equal(m.parseGetOption('{"option": "input:numlock_by_default", "bool": true, "set": true }'), true));
check(() => assert.equal(m.parseGetOption('{"option": "input:touchpad:tap-to-click", "bool": false, "set": false }'), false));
check(() => assert.equal(m.parseGetOption('no such option'), undefined));
for (const o of m.INPUT_OPTIONS.filter((x) => x.type === 'bool'))
    for (const real of [true, false])
        check(() => assert.equal(m.effective({}, { [o.hypr]: m.parseGetOption(JSON.stringify({ option: o.hypr, bool: real, set: true })) })[o.key], real,
            `${o.key}: shows ${real} when Hyprland has ${real}`));
check(() => assert.equal(m.parseGetOption('garbage'), undefined));
check(() => assert.equal(m.parseGetOption(''), undefined));
check(() => assert.equal(m.parseGetOption('null'), undefined));
check(() => assert.deepEqual(plain(m.parseSnapshot('{"int":30}\n{"str":""}\n\nbad line\n{"float":-0.2}\n', ['a', 'b', 'c', 'd', 'e'])),
    { a: 30, b: '', e: -0.2 }));
check(() => assert.deepEqual(plain(m.parseSnapshot('', ['a'])), {}));
check(() => assert.deepEqual(plain(m.parseSnapshot(undefined, ['a'])), {}));
check(() => assert.deepEqual(plain(m.parseSnapshot('{"int":1}', undefined)), {}));
// More names than lines: the missing ones are unknown.
check(() => assert.deepEqual(plain(m.parseSnapshot('{"int":1}', ['a', 'b'])), { a: 1 }));
check(() => assert.ok(m.hyprNames().includes('input:kb_options') && m.hyprNames().includes('input:touchpad:tap-to-click')));

// ---- what a control shows -------------------------------------------------
check(() => {
    const e = plain(m.effective({}, {}));
    assert.equal(e.repeatRate, 25);
    assert.equal(e.touchpadTapToClick, true);
    assert.equal(e.mouseAcceleration, 'adaptive');
    assert.equal(e.capsLock, 'normal');
    assert.equal(e.layoutSwitch, 'off');
});
check(() => {
    // Hyprland's real value is shown when nothing was stored.
    const e = plain(m.effective({}, { 'input:repeat_rate': 40, 'input:numlock_by_default': 1, 'input:touchpad:tap-to-click': 0, 'input:kb_options': 'caps:none', 'input:accel_profile': 'flat', 'input:sensitivity': 0.3 }));
    assert.equal(e.repeatRate, 40);
    assert.equal(e.numlock, true);
    assert.equal(e.touchpadTapToClick, false);
    assert.equal(e.capsLock, 'off');
    assert.equal(e.mouseAcceleration, 'flat');
    assert.equal(e.mouseSpeed, 0.3);
});
check(() => {
    // A stored value wins over Hyprland's.
    const e = plain(m.effective({ repeatRate: 60, capsLock: 'ctrl' }, { 'input:repeat_rate': 40, 'input:kb_options': 'caps:none' }));
    assert.equal(e.repeatRate, 60);
    assert.equal(e.capsLock, 'ctrl');
});
check(() => {
    // An unusable real value falls back to the default.
    const e = plain(m.effective({}, { 'input:accel_profile': '', 'input:repeat_rate': 'x', 'input:sensitivity': 99 }));
    assert.equal(e.mouseAcceleration, 'adaptive');
    assert.equal(e.repeatRate, 25);
    assert.equal(e.mouseSpeed, 1);
});

// movedTo: drop an item at a new place.
check(() => assert.deepEqual(plain(m.movedTo(['us', 'id', 'de', 'fr'], 0, 2)), ['id', 'de', 'us', 'fr']));
check(() => assert.deepEqual(plain(m.movedTo(['us', 'id', 'de', 'fr'], 3, 0)), ['fr', 'us', 'id', 'de']));
check(() => assert.deepEqual(plain(m.movedTo(['us', 'id', 'de'], 1, 1)), ['us', 'id', 'de']));
// Past either end is clamped; a bad source changes nothing.
check(() => assert.deepEqual(plain(m.movedTo(['us', 'id', 'de'], 0, 9)), ['id', 'de', 'us']));
check(() => assert.deepEqual(plain(m.movedTo(['us', 'id', 'de'], 2, -4)), ['de', 'us', 'id']));
check(() => assert.deepEqual(plain(m.movedTo(['us', 'id'], 5, 0)), ['us', 'id']));
check(() => assert.deepEqual(plain(m.movedTo(undefined, 0, 1)), []));
// The list passed in is not changed.
check(() => { const list = ['us', 'id']; m.movedTo(list, 0, 1); assert.deepEqual(list, ['us', 'id']); });

// ---- R52: gestures, devices, cursor -----------------------------------------
// (The theme's default "" means "the session's theme" and is never stored.)
for (const o of m.SHELL_OPTIONS.filter(o => o.type !== 'text'))
    check(() => assert.deepEqual(plain(m.withValue({}, o.key, o.def))[o.key], o.def, `${o.key}: default is valid`));
// Gestures are all off by default: nothing is written for them.
check(() => assert.deepEqual(plain(m.gestureList({})), []));
check(() => assert.equal(m.effective({}, {}).gestureSwipe, 'off'));
check(() => assert.equal(m.fileText({}, '').indexOf('hl.gesture'), -1));
check(() => assert.equal(m.withValue({}, 'gestureFingers', 5).gestureFingers, 4, 'fingers clamped to 3..4'));
check(() => assert.equal(m.withValue({}, 'gestureUp', 'explode').gestureUp, undefined));
check(() => {
    const v = { gestureSwipe: 'workspace', gestureFingers: 4, gestureUp: 'spotlight', gestureDown: 'fullscreen', gesturePinch: 'zoom' };
    assert.deepEqual(plain(m.gestureList(v)).map(g => g.direction + ':' + g.choice + ':' + g.fingers),
        ['horizontal:workspace:4', 'up:spotlight:4', 'down:fullscreen:4', 'pinch:zoom:4']);
    const evals = plain(m.gestureEvals(v, ['qs', '-c', 'dynoshell']));
    assert.equal(evals.length, 4);
    // Each first removes a gesture on the same fingers and direction.
    assert.ok(evals.every(e => e.startsWith('pcall(hl.gesture, { fingers = 4, direction = ')));
    assert.ok(evals[0].endsWith('hl.gesture({ fingers = 4, direction = "horizontal", action = "workspace" })'));
    assert.ok(evals[1].indexOf('action = hl.dsp.exec_cmd("qs -c dynoshell ipc call island toggle spotlight")') > 0);
    assert.ok(evals[3].indexOf('action = "cursor_zoom", zoom_level = "2", mode = "live"') > 0);
    // In the file each one is wrapped in pcall so a clash never breaks hyprland.lua.
    const file = m.fileText(v, '', ['qs', '-c', 'dynoshell']);
    assert.equal(file.split('\n').filter(l => l.startsWith('pcall(hl.gesture, {')).length, 4);
});
// A path with a space is quoted for the shell, and the quote escaped for Lua.
check(() => assert.ok(m.gestureTable({ fingers: 3, direction: 'up', choice: 'dashboard' }, ['qs', '-p', '/my dir'])
    .indexOf(`hl.dsp.exec_cmd("qs -p '/my dir' ipc call island toggle dashboard")`) > 0));

// Devices.
check(() => {
    let v = m.withDeviceValue({}, 'logitech-mouse', 'speed', 0.25);
    v = m.withDeviceValue(v, 'logitech-mouse', 'acceleration', 'flat');
    v = m.withDeviceValue(v, 'bcm5974', 'naturalScroll', true);
    assert.deepEqual(plain(m.deviceLua(v)), [
        'hl.device({ name = "bcm5974", natural_scroll = true })',
        'hl.device({ name = "logitech-mouse", sensitivity = 0.25, accel_profile = "flat" })']);
    // Round trip through the stored text.
    assert.deepEqual(plain(m.parse(m.serialize(v))), plain(v));
    // Bad names, fields and values change nothing.
    assert.deepEqual(plain(m.withDeviceValue(v, 'bad name', 'speed', 0)), plain(v));
    assert.deepEqual(plain(m.withDeviceValue(v, 'x', 'turbo', 1)), plain(v));
    assert.deepEqual(plain(m.withDeviceValue(v, 'x', 'acceleration', 'warp')), plain(v));
    assert.equal(m.withDeviceValue(v, 'x', 'speed', 9).devices.x.speed, 1, 'clamped');
    // Removing one device keeps the other and needs a reload.
    const less = m.withoutDevice(v, 'bcm5974');
    assert.deepEqual(Object.keys(less.devices), ['logitech-mouse']);
    assert.equal(m.needsReload(v, less), true);
    assert.equal(m.withoutDevice(less, 'logitech-mouse').devices, undefined);
    assert.equal(m.needsReload(less, m.withDeviceValue(less, 'logitech-mouse', 'leftHanded', true)), false, 'adding needs no reload');
});
check(() => {
    const raw = { devices: { 'ok-1': { speed: 0.5, junk: 1 }, 'bad name': { speed: 1 }, 'empty': {}, 'arr': [1] } };
    assert.deepEqual(plain(m.parse(JSON.stringify(raw))).devices, { 'ok-1': { speed: 0.5 } });
    const many = { devices: {} };
    for (let i = 0; i < 20; i++) many.devices['d' + String(i).padStart(2, '0')] = { leftHanded: true };
    assert.equal(Object.keys(m.parse(JSON.stringify(many)).devices).length, m.MAX_DEVICES);
});
check(() => {
    const e = plain(m.deviceEffective({ devices: { a: { speed: 0.5 } } }, 'a', { mouseSpeed: 0, mouseAcceleration: 'flat' }));
    assert.equal(e.custom, true); assert.equal(e.speed, 0.5); assert.equal(e.acceleration, 'flat'); assert.equal(e.scrollSpeed, 1);
    assert.equal(m.deviceEffective({}, 'b', {}).custom, false);
});
// Gesture changes need a reload (Hyprland cannot replace one at run time); a plain option does not.
check(() => assert.equal(m.needsReload({}, { gestureSwipe: 'workspace' }), true));
check(() => assert.equal(m.needsReload({}, { mouseSpeed: 0.2 }), false));

// hyprctl -j devices
check(() => assert.deepEqual(plain(m.parseDevices(JSON.stringify({ mice: [
    { name: 'zz-mouse' }, { name: 'apple-spi-touchpad' }, { name: 'zz-mouse' }, { name: 'bad name' }, {} ] }))), [
    { name: 'apple-spi-touchpad', touchpad: true }, { name: 'zz-mouse', touchpad: false }]));
check(() => assert.deepEqual(plain(m.parseDevices('nope')), []));
check(() => assert.deepEqual(plain(m.parseDevices('{"keyboards":[]}')), []));
check(() => assert.equal(m.isTouchpadName('bcm5974'), true));
check(() => assert.equal(m.isTouchpadName('elan0501:00-04f3:3060-touchpad'), true));
check(() => assert.equal(m.deviceLabel('logitech-usb-receiver'), 'Logitech Usb Receiver'));

// Cursor.
check(() => assert.equal(m.cursorChoice({}, 'Adwaita', 24), null));
check(() => assert.deepEqual(plain(m.cursorChoice({ cursorSize: 32 }, 'Adwaita', 24)), { theme: 'Adwaita', size: 32 }));
check(() => assert.deepEqual(plain(m.cursorChoice({ cursorSize: 32 }, '', 24)), { theme: 'default', size: 32 }));
check(() => assert.deepEqual(plain(m.cursorChoice({ cursorTheme: 'Bibata' }, 'Adwaita', 30)), { theme: 'Bibata', size: 30 }));
check(() => assert.deepEqual(plain(m.cursorNow({}, 'Adwaita', 30)), { theme: 'Adwaita', size: 30 }));
check(() => assert.deepEqual(plain(m.cursorNow({}, '', 'x')), { theme: 'default', size: 24 }));
for (const bad of ['../etc', 'a/b', '', ' lead', 'x'.repeat(70), 'new\nline', 7])
    check(() => assert.equal(m.withValue({}, 'cursorTheme', bad).cursorTheme, undefined, `theme ${JSON.stringify(bad)} refused`));
check(() => assert.equal(m.withValue({}, 'cursorTheme', 'Bibata Modern Ice').cursorTheme, 'Bibata Modern Ice'));
check(() => assert.equal(m.withValue({}, 'cursorSize', 500).cursorSize, 96));
check(() => {
    const file = m.fileText({ cursorTheme: 'Bibata-Modern-Ice', cursorSize: 32 }, '');
    assert.ok(file.indexOf('hl.env("XCURSOR_THEME", "Bibata-Modern-Ice")') > 0);
    assert.ok(file.indexOf('hl.env("XCURSOR_SIZE", "32")') > 0);
    assert.equal(file.indexOf('hl.config'), -1);
});
// New hl.config options use the right sections.
check(() => assert.equal(m.configLua({ swipeDistance: 450, cursorHideAfter: 3, touchpadThreeFingerDrag: 1 }, ''),
    'hl.config({ cursor = { inactive_timeout = 3 }, gestures = { workspace_swipe_distance = 450 }, input = { touchpad = { drag_3fg = 1 } } })'));

// ---- R53: windows, window rules, animations, colour filter -----------------
check(() => assert.equal(m.configLua({ gapsIn: 8, rounding: 12, windowLayout: 'master', snapFloating: true, zoomFactor: 2 }, ''),
    'hl.config({ cursor = { zoom_factor = 2 }, decoration = { rounding = 12 }, general = { gaps_in = 8, layout = "master", snap = { enabled = true } } })'));
// R70: Hyprland 0.57 rounds up to 100 px (20 before; configLua keeps to what the running one takes).
check(() => assert.equal(m.withValue({}, 'rounding', 999).rounding, 100, 'rounding is capped at Hyprland\'s 100'));
check(() => assert.equal(m.withValue({}, 'windowLayout', 'scrolling').windowLayout, 'scrolling'));
check(() => assert.equal(m.withValue({}, 'windowLayout', 'spiral').windowLayout, undefined, 'unknown layout refused'));
check(() => assert.equal(m.withValue({}, 'zoomFactor', 0.5).zoomFactor, 1));
// Gaps are read back from Hyprland's "css" answer.
check(() => assert.equal(m.parseGetOption('{"option":"general:gaps_in","css":"8 8 8 8","set":true}'), 8));
check(() => assert.equal(m.parseGetOption('{"option":"general:gaps_in","css":"","set":true}'), undefined));
check(() => assert.equal(m.effective({}, { 'general:gaps_out': 12 }).gapsOut, 12));
check(() => assert.equal(m.effective({}, {}).windowAnimation, 'hyprland'));

// Rules: only known apps and actions, values in range, no repeats, at most 20.
check(() => assert.deepEqual(plain(m.cleanRules([
    { app: 'kitty', action: 'float' },
    { app: 'kitty', action: 'workspace', value: 42 },
    { app: 'org.gnome.Nautilus', action: 'opacity', value: 0.1 },
    { app: 'bad app', action: 'float' },
    { app: 'kitty', action: 'explode' },
    { app: 'kitty', action: 'workspace' },
    { app: 'kitty', action: 'float' },
    'junk', null])), [
    { app: 'kitty', action: 'workspace', value: 10 },
    { app: 'org.gnome.Nautilus', action: 'opacity', value: 0.3 },
    { app: 'kitty', action: 'float', value: true }]));
check(() => assert.equal(m.cleanRules('nope').length, 0));
check(() => assert.equal(m.cleanRules(Array.from({ length: 30 }, (_, i) => ({ app: 'app' + i, action: 'float' }))).length, 20));
check(() => assert.deepEqual(plain(m.parse(JSON.stringify({ windowRules: [{ app: 'kitty', action: 'pin' }] }))), { windowRules: [{ app: 'kitty', action: 'pin', value: true }] }));
check(() => assert.equal(m.withRules({ windowRules: [{ app: 'a', action: 'float', value: true }] }, []).windowRules, undefined));
check(() => assert.equal(m.classPattern('org.gnome.Nautilus'), '^(org\\.gnome\\.Nautilus)$'));
check(() => assert.deepEqual(plain(m.rulesLua({ windowRules: [
    { app: 'kitty', action: 'workspace', value: 3 }, { app: 'mpv', action: 'no-blur', value: true }, { app: 'feh', action: 'opacity', value: 0.85 }] })), [
    'hl.window_rule({ name = "dynoshell-rule-1", match = { class = "^(kitty)$" }, workspace = "3" })',
    'hl.window_rule({ name = "dynoshell-rule-2", match = { class = "^(mpv)$" }, no_blur = true })',
    'hl.window_rule({ name = "dynoshell-rule-3", match = { class = "^(feh)$" }, opacity = "0.85" })']));
check(() => assert.deepEqual(plain(m.rulesLua({})), []));
// R70: Hyprland centres and pins only floating windows, so these rules also float.
check(() => assert.deepEqual(plain(m.rulesLua({ windowRules: [{ app: 'mpv', action: 'center' }, { app: 'mpv', action: 'pin' }] })), [
    'hl.window_rule({ name = "dynoshell-rule-1", match = { class = "^(mpv)$" }, float = true, center = true })',
    'hl.window_rule({ name = "dynoshell-rule-2", match = { class = "^(mpv)$" }, float = true, pin = true })']));

// Animations: "hyprland" writes nothing; a style adds one curve and one animation.
check(() => assert.deepEqual(plain(m.animationLua({})), []));
check(() => {
    const lines = m.animationLua({ windowAnimation: 'popin', workspaceAnimation: 'slidevert', animationSpeed: 4 });
    // R70: the parts too (windowsIn, ...). Hyprland's example hyprland.lua sets
    // them, and a part that was set no longer follows "windows".
    assert.deepEqual(plain(lines.map((l) => /^hl\.(\w+)\((?:\{ leaf = )?"(\w+)"/.exec(l).slice(1).join(' '))), ['curve dynoshell',
        'animation windows', 'animation windowsIn', 'animation windowsOut', 'animation windowsMove',
        'animation workspaces', 'animation workspacesIn', 'animation workspacesOut']);
    assert.equal(lines[1], 'hl.animation({ leaf = "windows", enabled = true, speed = 4, bezier = "dynoshell", style = "popin 80%" })');
    assert.equal(lines[2], 'hl.animation({ leaf = "windowsIn", enabled = true, speed = 4, bezier = "dynoshell", style = "popin 80%" })');
    assert.equal(lines[5], 'hl.animation({ leaf = "workspaces", enabled = true, speed = 4, bezier = "dynoshell", style = "slidevert" })');
});
const offLeaves = (values) => plain(m.animationLua(values)).map((l) => /leaf = "(\w+)", enabled = false/.exec(l)[1]);
check(() => assert.deepEqual(offLeaves({ windowAnimation: 'fade' }), ['windows', 'windowsIn', 'windowsOut', 'windowsMove']));
check(() => assert.deepEqual(offLeaves({ windowAnimation: 'off', workspaceAnimation: 'off' }), ['windows', 'windowsIn', 'windowsOut', 'windowsMove',
    'fade', 'fadeIn', 'fadeOut', 'workspaces', 'workspacesIn', 'workspacesOut']));

// Border colour: only when turned on and the accent is readable.
// R70: the accent colour border is a colour of its own now; the old switch becomes it.
check(() => assert.deepEqual(plain(m.parse('{"borderAccent":true}')), { borderActive: { colours: ['theme/93'], angle: 0 } }));
check(() => assert.deepEqual(plain(m.parse('{"borderAccent":false}')), {}));
check(() => assert.deepEqual(plain(m.parse('{"borderAccent":true,"borderActive":{"colours":["black"],"angle":0}}')), { borderActive: { colours: ['black'], angle: 0 } }));
check(() => assert.equal(m.configLua(m.parse('{"borderAccent":true}'), null, null, { accent: '#3d7bff' }),
    'hl.config({ general = { col = { active_border = "rgba(3d7bffed)" } } })'));
check(() => assert.equal(m.configLua(m.parse('{"borderAccent":true}'), null, null, { accent: 'nope' }), '', 'not sent while the accent is unknown'));

// Colour filter: a shipped shader, never a path from the settings file.
check(() => assert.equal(m.filterShader({ colourFilter: 'deutan' }, '/opt/ds/assets/shaders/'), '/opt/ds/assets/shaders/deutan.frag'));
check(() => assert.equal(m.filterShader({ colourFilter: 'off' }, '/x'), ''));
check(() => assert.equal(m.filterShader({ colourFilter: 'deutan' }, ''), ''));
check(() => assert.equal(m.withValue({}, 'colourFilter', '/etc/passwd').colourFilter, undefined));
check(() => {
    const fs = require('node:fs');
    const path = require('node:path');
    for (const file of Object.values(m.COLOUR_FILTERS))
        assert.ok(fs.existsSync(path.join(__dirname, '..', '..', 'assets', 'shaders', file)), `${file} is shipped`);
});

// Reload: animations, rules, the filter and the border can only be undone by a reload.
check(() => assert.equal(m.needsReload({ windowAnimation: 'slide' }, {}), true));
check(() => assert.equal(m.needsReload({}, { windowRules: [{ app: 'a', action: 'float', value: true }] }), true));
check(() => assert.equal(m.needsReload({ gapsIn: 3 }, { gapsIn: 9 }), false));

// The whole file: every new section, in order.
check(() => {
    const file = m.fileText({ borderActive: { colours: ['theme'], angle: 0 }, windowAnimation: 'slide', colourFilter: 'greyscale',
        windowRules: [{ app: 'kitty', action: 'float', value: true }] }, '', ['qs'], { context: { accent: '#112233' }, shaderDir: '/s' });
    assert.ok(file.includes('active_border = "rgba(112233ff)"'), 'the theme colour is in the file');
    const order = ['-- Window and workspace animations', '-- Window rules', '-- Colour filter'];
    let at = -1;
    for (const title of order) {
        const i = file.indexOf(title);
        assert.ok(i > at, `${title} in order`);
        at = i;
    }
    assert.ok(file.includes('screen_shader = "/s/greyscale.frag"'));
});

// R53: the zoom shortcut switches between no zoom and the chosen level.
check(() => assert.equal(m.zoomToggleTarget({}, {}), 2));
check(() => assert.equal(m.zoomToggleTarget({}, { zoomFactor: 1 }), 2));
check(() => assert.equal(m.zoomToggleTarget({ zoomLevel: 3.5 }, { zoomFactor: 1 }), 3.5));
check(() => assert.equal(m.zoomToggleTarget({ zoomLevel: 3.5 }, { zoomFactor: 2.2 }), 1));
check(() => assert.equal(m.zoomToggleTarget(null, null), 2));
check(() => assert.equal(m.zoomToggleTarget({ zoomLevel: 99 }, {}), 5));
check(() => assert.equal(m.parse('{"zoomLevel": 9}').zoomLevel, 5, 'zoom level is capped'));
check(() => assert.equal(m.parse('{"zoomLevel": "x"}').zoomLevel, undefined));

// R53: rule words for the Windows page.
check(() => assert.equal(m.ruleLabel({ app: 'firefox', action: 'workspace', value: 3 }), 'Opens on workspace 3'));
check(() => assert.equal(m.ruleLabel({ app: 'mpv', action: 'opacity', value: 0.8 }), 'Opacity 80 %'));
check(() => assert.equal(m.ruleLabel({ app: 'pavucontrol', action: 'float' }), 'Opens floating'));
check(() => assert.equal(m.ruleLabel({ app: 'mpv', action: 'center' }), 'Opens floating in the centre'));
check(() => assert.equal(m.ruleLabel({ app: 'mpv', action: 'pin' }), 'Floats on every workspace'));
check(() => assert.equal(m.ruleLabel({ app: 'x', action: 'no-blur' }), 'No blur behind it'));
check(() => assert.equal(m.ruleLabel({ app: 'bad class!', action: 'float' }), ''));
check(() => assert.equal(m.ruleLabel(null), ''));

// R70: what Hyprland refused, in its own words, without the Lua text it repeats.
check(() => assert.equal(m.errorText('error: hl.config({ general = { gaps_inn = 12 } })\nhl.config({ general = { border_size = 99 } }):2: error setting \'general.border_size\': value 99 is more than the maximum of 20'),
    "error setting 'general.border_size': value 99 is more than the maximum of 20"));
check(() => assert.equal(m.errorText('error: bad option'), 'bad option'));
check(() => assert.equal(m.errorText('Hyprland IPC didn\'t respond in time'), "Hyprland IPC didn't respond in time"));
check(() => assert.equal(m.errorText(''), ''));
check(() => assert.ok(m.errorText('error: ' + 'x'.repeat(500)).length <= 160));

console.log(`ok   input-settings: ${cases} cases`);
