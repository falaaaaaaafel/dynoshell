#!/usr/bin/env node
'use strict';

// Settings > Windows, the Styles tab (R70): complete looks for windows, the
// way back to the one before, and looks of the person's own.

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/WindowStyles.js');
const I = load('components/data/InputSettings.js');
const W = load('components/data/WindowOptions.js');
const T = load('components/theme/ThemeTints.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };
const stored = (values) => I.parse(I.serialize(values));

// ---- the ready-made ones ------------------------------------------------------------
check(() => assert.ok(m.STYLES.length >= 12));
check(() => assert.equal(new Set(m.STYLES.map((s) => s.id)).size, m.STYLES.length));
check(() => assert.equal(new Set(m.STYLES.map((s) => s.label)).size, m.STYLES.length));
check(() => assert.equal(new Set(m.STYLES.map((s) => m.same(m.valuesOf(s)))).size, m.STYLES.length, 'no two are the same'));
for (const key of Object.keys(m.BASE)) check(() => assert.ok(m.KEYS.includes(key), `${key} belongs to a look`));
// Nothing about layouts, behaviour, rules or the keyboard is in a look.
for (const key of ['windowLayout', 'gapsWorkspaces', 'focusOnActivate', 'windowRules', 'places', 'layerRules', 'curves', 'repeatRate', 'styles', 'styleBefore', 'mouseSpeed'])
    check(() => assert.equal(m.KEYS.includes(key), key === 'gapsWorkspaces', key));

for (const style of m.STYLES) {
    const values = m.valuesOf(style);
    check(() => assert.ok(style.help && style.help.length <= 60, `${style.id}: a short line about it`));
    for (const key of Object.keys(style.values)) check(() => assert.ok(m.KEYS.includes(key), `${style.id}: ${key}`));
    // Every value is valid, so nothing of it is lost when it is stored.
    check(() => assert.equal(m.same(stored(values)), m.same(values), `${style.id}: ${Object.keys(values).filter((k) => m.same(stored(values)[k]) !== m.same(values[k]))}`));
    // One that needs another option brings it along.
    for (const key of Object.keys(style.values)) {
        const needs = W.option(key) && W.option(key).needs;
        for (const other of Object.keys(needs || {})) check(() => assert.ok([].concat(plain(needs[other])).includes(values[other]), `${style.id}: ${key} needs ${other}`));
    }
    const put = stored(m.applied({}, values));
    check(() => assert.equal(m.current(put), style.id));
    check(() => assert.ok(I.windowLua(put, null, { accent: '#33CCFF' }).length + I.configLua(put, {}, null, { accent: '#33CCFF' }).length > 0));
    const pic = m.picture(values);
    for (const key of ['borderActive', 'borderInactive', 'shadowColours', 'shadowColoursInactive', 'glowColours', 'glowColoursInactive'])
        for (const colour of pic[key].colours) check(() => assert.ok(T.parseSpec(colour), `${style.id}: ${key} ${colour}`));
    check(() => assert.equal(m.turns(values), ['neon', 'rainbow'].includes(style.id)));
}
// Black text on a black border would be all one could see: every look shows which window has focus.
for (const style of m.STYLES.filter((s) => s.id !== 'phone')) {
    const v = m.valuesOf(style);
    const seen = (k) => m.same([v['border' + k], v.windowShadow && v[k === 'Active' ? 'shadowColours' : 'shadowColoursInactive']]);
    check(() => assert.notEqual(seen('Active'), seen('Inactive'), `${style.id}: the window with focus looks different`));
}

// ---- putting one on, and back -----------------------------------------------------------
const mine = stored({ repeatRate: 30, gapsIn: 9, gapsOutTop: 50, windowLayout: 'master', animations: { fadeIn: { on: false } }, windowRules: [{ match: { app: 'foot' }, set: { float: true } }] });
const gnome = m.valuesOf(m.STYLES.find((s) => s.id === 'gnome'));
const on = stored(m.applied(mine, gnome));
check(() => assert.equal(m.current(on), 'gnome'));
check(() => assert.deepEqual([on.repeatRate, on.windowLayout, on.windowRules.length], [30, 'master', 1], 'what is not a look stays'));
check(() => assert.deepEqual([on.gapsOutTop, on.animations], [undefined, undefined], 'what the style does not name goes back to the config'));
check(() => assert.deepEqual(plain(on.styleBefore), { gapsIn: 9, gapsOutTop: 50, animations: { fadeIn: { on: false } } }));
check(() => assert.equal(m.same(stored(m.applied(on, gnome))), m.same(on), 'the same style again does not lose the way back'));
const back = stored(m.applied(on, on.styleBefore));
check(() => assert.equal(m.same(m.lookOf(back)), m.same(m.lookOf(mine))));
check(() => assert.equal(m.current(stored(m.applied(back, back.styleBefore))), 'gnome', 'and once more puts it on again'));
// From nothing at all: the way back is an empty look, which is kept too.
const first = stored(m.applied({}, gnome));
check(() => assert.deepEqual(plain(first.styleBefore), {}));
check(() => assert.deepEqual(plain(m.lookOf(m.applied(first, first.styleBefore))), {}));
check(() => assert.equal(m.current({}), ''));
check(() => assert.equal(m.current({ ...on, gapsIn: 1 }), '', 'a changed style is no longer that style'));

// Hyprland has to reload when something leaves the values, not for new ones.
check(() => assert.equal(I.needsReload({}, first), false));
check(() => assert.equal(I.needsReload(mine, on), true));
check(() => assert.equal(I.needsReload(first, stored(m.applied(first, {}))), true));
check(() => assert.equal(I.needsReload(on, stored(m.applied(on, { ...gnome, gapsIn: 7 }))), false));

// ---- own styles -----------------------------------------------------------------------------
const effective = { gapsIn: 5, gapsOut: 20, rounding: 33, windowBlur: true, borderActive: { colours: ['#123456'], angle: 0 }, windowLayout: 'master', gapsOutTop: 20 };
const kept = stored(m.saved({ rounding: 7, windowAnimation: 'fade' }, '  My\nlook ', effective));
check(() => assert.deepEqual(plain(kept.styles), [{ id: 'mine-1', name: 'My look', values: { gapsIn: 5, gapsOut: 20, rounding: 7, borderActive: { colours: ['#123456'], angle: 0 }, windowBlur: true, windowAnimation: 'fade' } }]));
check(() => assert.equal(kept.rounding, 7, 'the settings themselves stay'));
const two = stored(m.saved(kept, '', effective));
check(() => assert.deepEqual(plain(two.styles.map((s) => [s.id, s.name])), [['mine-1', 'My look'], ['mine-2', 'My style 2']]));
check(() => assert.equal(m.current(stored(m.applied(two, two.styles[0].values))), 'mine-1'));
check(() => assert.equal(stored({ styles: Array.from({ length: 30 }, (_, i) => ({ id: 'mine-' + i, name: 'x', values: { gapsIn: 1 } })) }).styles.length, m.MAX_STYLES));
check(() => assert.equal(stored({ styles: [{ id: 'gnome', name: 'x', values: { gapsIn: 1 } }, { id: 'mine-1', name: '', values: { gapsIn: 1 } }, { id: 'mine-2', name: 'x', values: { windowLayout: 'master', nope: 1 } }, null, 3] }).styles, undefined));
check(() => assert.equal(stored({ styleBefore: 3 }).styleBefore, undefined));
check(() => assert.deepEqual(plain(stored({ styleBefore: { gapsIn: 900, rounding: 4, repeatRate: 3 } }).styleBefore), { gapsIn: W.clean(W.option('gapsIn'), 900), rounding: 4 }));
// Twelve full styles beside the settings still fit into what is kept.
let full = on;
for (let i = 0; i < m.MAX_STYLES; i++) full = m.saved({ ...full, ...m.valuesOf(m.STYLES.find((s) => s.id === 'rainbow')) }, 'A name of thirty letters here ' + i, effective);
check(() => assert.ok(I.serialize(full).length < I.MAX_JSON / 1.5, String(I.serialize(full).length)));

// ---- a mixed one ------------------------------------------------------------------------------
for (const seed of [[0], [0.999], [0.1, 0.5, 0.9, 0.3, 0.7], [0.45, 0.2, 0.55, 0.6, 0.85]]) {
    let i = 0;
    const mix = m.mixed(() => seed[i++ % seed.length]);
    check(() => assert.equal(m.same(stored(mix)), m.same(mix)));
    for (const key of Object.keys(m.BASE)) check(() => assert.ok(key in mix, key));
}
check(() => assert.equal(m.same(m.mixed(() => 0)), m.same(m.valuesOf(m.STYLES[0]))));

// ---- what an older Hyprland cannot do -------------------------------------------------------------
const old = { 'decoration:rounding': { type: 'number', value: 4, def: 0, min: 0, max: 20 } };
check(() => assert.equal(m.missing(m.valuesOf(m.STYLES.find((s) => s.id === 'jelly')), old), 'Its wobble needs Hyprland 0.57.'));
check(() => assert.equal(m.missing(m.valuesOf(m.STYLES.find((s) => s.id === 'frost')), old), 'Its glass needs Hyprland 0.57.'));
check(() => assert.equal(m.missing(gnome, old), ''));

console.log(`ok   window-styles: ${cases} cases`);
