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
check(() => assert.equal(new Set(m.OPTIONS.map(o => o.path.join('.'))).size, m.OPTIONS.length, 'Lua paths are unique'));
for (const o of m.OPTIONS) {
    check(() => assert.equal(o.path[0], 'input'));
    // Hyprland writes a dash where the Lua name has an underscore (`tap-to-click` / `tap_to_click`).
    check(() => assert.equal(o.hypr.replace(/-/g, '_'), o.path.join(':'), `${o.key}: hypr name matches the Lua path`));
    check(() => assert.ok(['bool', 'int', 'real', 'choice'].includes(o.type)));
    // The default is itself a valid value.
    check(() => assert.equal(m.withValue({}, o.key, o.def)[o.key], o.def, `${o.key}: default is valid`));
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

console.log(`ok   input-settings: ${cases} cases`);
