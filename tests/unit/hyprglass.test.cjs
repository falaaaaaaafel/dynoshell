#!/usr/bin/env node
'use strict';

// The glass of the HyprGlass plugin (Settings > Liquid Glass, R79): its rows and presets, what is kept of
// a person's changes, and the Lua that is sent. Names and numbers were read from HyprGlass 1.3.0.

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const H = load('components/data/HyprGlass.js');
const W = load('components/data/WindowOptions.js');
const plain = (v) => (v === undefined ? v : JSON.parse(JSON.stringify(v)));
let cases = 0;
const check = (fn) => { fn(); cases++; };
const eq = (a, b, words) => check(() => assert.deepEqual(plain(a), plain(b), words));
const ok = (v, words) => check(() => assert.ok(v, words));

// ---- rows ----------------------------------------------------------------------------
eq(new Set(H.OPTIONS.map((o) => o.key)).size, H.OPTIONS.length, 'no key twice');
eq(new Set(H.OPTIONS.map((o) => o.title)).size, H.OPTIONS.length, 'no title twice');
const groups = ['main', ...H.GROUPS.map((g) => g.id)];
for (const o of H.OPTIONS) {
    ok(groups.includes(o.group), `${o.key} stands somewhere`);
    ok(/^[a-z_]+$/.test(o.key) && o.title && o.words, o.key);
    for (const dark of [true, false]) {
        const def = H.presetValues('none', dark)[o.key];
        eq(W.clean(o, def), def, `${o.key}: its default is valid`);
    }
    for (const need of [...Object.keys(o.needs || {}), ...(o.needsMore ? [o.needsMore] : [])])
        ok(H.option(need), `${o.key} needs ${need}, which is a row`);
    ok(o.type === 'real' || o.type === 'int' ? o.min < o.max && (o.usual === undefined || o.usual < o.max) : true, o.key);
}
for (const g of groups)
    ok(H.rowsOf(g).length >= 4, `${g} has rows`);
ok(H.rowsOf('main').length <= 10, 'the short list is short');
eq(groups.reduce((n, g) => n + H.rowsOf(g).length, 0), H.OPTIONS.length);
eq(H.searchEntries().map((e) => e.title), H.OPTIONS.map((o) => o.title));

// ---- presets -------------------------------------------------------------------------
eq(H.FIRST, 'pomme');
for (const p of H.PRESETS) {
    for (const [part, dark] of [['all', true], ['dark', true], ['light', false]]) {
        for (const key of Object.keys(p[part])) {
            const o = H.option(key);
            ok(o, `${p.id}: ${key} is a row`);
            eq(W.clean(o, p[part][key]), p[part][key], `${p.id}: ${key} is valid`);
            eq(!!o.theme, part !== 'all', `${p.id}: ${key} stands in the right part`);
            eq(H.presetValues(p.id, dark)[key], p[part][key]);
        }
    }
    eq(H.clean({ preset: p.id }), { preset: p.id, all: {}, dark: {}, light: {} });
    ok(!H.isOwn(H.clean({ preset: p.id })));
}
eq([H.presetValues('pomme', true).refraction_strength, H.presetValues('pomme', true).brightness, H.presetValues('pomme', false).brightness], [2, 1.1, 0.8]);

// ---- reading and changing --------------------------------------------------------------
for (const junk of [undefined, null, 7, 'x', [], { preset: 'nope' }, { all: 3, dark: null, light: 'x' }, { all: { nope: 1, brightness: 1 }, dark: { blur_strength: 1, brightness: 'high' } }])
    eq(H.stored(H.clean(junk)), undefined, `junk: ${JSON.stringify(junk)}`);

const pomme = H.clean({});
const more = H.withValue(pomme, 'refraction_strength', 5, true);
eq(more, { preset: 'pomme', all: { refraction_strength: 5 }, dark: {}, light: {} });
eq(H.stored(more), { all: { refraction_strength: 5 } });
eq(pomme, { preset: 'pomme', all: {}, dark: {}, light: {} }, 'the one before is not touched');
eq(H.withValue(more, 'refraction_strength', 2, true), pomme, 'the value of the preset is no change');
eq(H.withValue(more, 'refraction_strength', undefined, true), pomme);
eq(H.withValue(more, 'refraction_strength', 'much', true), pomme, 'nonsense is not kept');
eq(H.withValue(more, 'refraction_strength', 99, true).all.refraction_strength, 12, 'too much is the most there is');
eq(H.withValue(more, 'nope', 1, true), more);
const dim = H.withValue(more, 'brightness', 0.5, false);
eq(dim, { preset: 'pomme', all: { refraction_strength: 5 }, dark: {}, light: { brightness: 0.5 } }, 'brightness counts for the theme that is on');
eq([H.valuesOf(dim, false).brightness, H.valuesOf(dim, true).brightness, H.valuesOf(dim, true).refraction_strength], [0.5, 1.1, 5]);
eq([H.changes(dim, true), H.changes(dim, false)], [{ refraction_strength: 5 }, { refraction_strength: 5, brightness: 0.5 }]);
eq(H.changedKeys(dim).sort(), ['brightness', 'refraction_strength']);
eq(H.without(dim, ['brightness']), more, 'a row goes back in both themes');
eq(H.without(dim, H.OPTIONS.map((o) => o.key)), pomme);
eq(H.clean(H.stored(dim)), dim, 'kept and read again');
// What a person had in their own config.
const own = H.clean({ all: { blur_strength: 1, glass_opacity: 1, refraction_strength: 0.9, chromatic_aberration: 3, edge_height: 0, edge_thickness_px: 0 } });
eq(own.all, { refraction_strength: 0.9, chromatic_aberration: 3 }, 'only what differs from the preset');
ok(H.isOwn(own));

// ---- rows that do something ------------------------------------------------------------
const shown = (pane, dark) => H.OPTIONS.filter((o) => H.inUse(o, H.valuesOf(pane, dark))).map((o) => o.key);
ok(!shown(pomme, true).includes('fresnel_reflection') && shown(H.withValue(pomme, 'edge_height', 20, true), true).includes('fresnel_reflection'));
ok(shown(pomme, true).includes('edge_thickness') && !shown(H.withValue(pomme, 'edge_thickness_px', 20, true), true).includes('edge_thickness'), 'one of the two widths');
ok(shown(pomme, true).includes('bevel_size') && !shown(H.withValue(pomme, 'bevel_strength', 0, true), true).includes('bevel_size'));
ok(!shown(pomme, true).includes('adaptive_contrast') && shown(H.withValue(pomme, 'adaptive_mode', 'local', true), true).includes('adaptive_spread'));
ok(!shown(H.withValue(H.withValue(pomme, 'xray', true, true), 'frost', 0.5, true), true).includes('frost_blur'), 'no frost where no window shows through');

// ---- what is sent ----------------------------------------------------------------------
const context = { accent: '#112233', shadow: '#000000', shadowOpacity: 1 };
const lines = plain(H.lua(dim, false, context, ['EXTRA']));
eq([lines[0], lines[2], lines.at(-1)], ['if hl.plugin.hyprglass then', 'EXTRA', 'end']);
const sent = lines[1];
ok(sent.includes('default_preset = "default"') && !H.preset(H.NO_PRESET), 'no preset of the plugin wins over the values');
ok(sent.includes('default_theme = "light"'));
const [dark, light] = [/dark = \{ (.*?) \}/.exec(sent)[1], /, light = \{ (.*?) \}/.exec(sent)[1]];
for (const part of [dark, light])
    eq(part.split(', ').map((f) => f.split(' = ')[0]), H.OPTIONS.map((o) => o.key), 'every value, for both themes');
ok(dark.includes('brightness = 1.1,') && light.includes('brightness = 0.5,') && dark.includes('refraction_strength = 5,') && light.includes('refraction_strength = 5,'));
ok(dark.includes('tint_color = 0x1a1a1a4a') && light.includes('tint_color = 0xffffff6b'), 'red, green, blue, then how solid');
ok(dark.includes('fresnel_color = 0xffffff00'), 'nothing of a colour is nothing');
ok(dark.includes('xray = 0,') && dark.includes('adaptive_mode = "pixel"'));
ok(H.lua(H.withValue(pomme, 'tint_color', 'theme/50', true), true, context)[1].includes('tint_color = 0x11223380'), 'a colour of the theme');
ok(!/undefined|NaN|null|object/.test(lines.join()), 'nothing is missing');
ok(!sent.includes('enabled'), 'whether it draws goes apart, under Gaming and the rest');
eq(H.onLua(), 'if hl.plugin.hyprglass then hl.plugin.hyprglass.config({ enabled = true }) end');
ok(H.idleLua('abc_1_2').includes('os.getenv("HYPRLAND_INSTANCE_SIGNATURE") == "abc_1_2"') && H.idleLua('a').includes('enabled = false'));

// ---- the pictures ----------------------------------------------------------------------
// GlassPicture.qml draws the panes of the Island, so what it gets must be good for those.
const SCHEMA = load('components/data/ConfigSchema.js').SCHEMA;
const fits = (f, v) => (f.t === 'int' ? Number.isInteger(v) && v >= f.min && v <= f.max : f.t === 'bool' ? typeof v === 'boolean' : new RegExp(f.pattern).test(v));
const drawn = (values, words) => {
    const p = H.picture(values);
    for (const [key, value] of Object.entries(p.look))
        ok(fits(SCHEMA.find((f) => f.k === key), value), `${words}: ${key} = ${value} can be drawn`);
    ok(p.haze >= 0 && p.haze <= 2, words);
    ok(Object.values(H.blurOf(values)).every((v) => typeof v === 'boolean' || Number.isFinite(v)), words);
    return JSON.stringify(p);
};
for (const dark of [true, false]) {
    const all = H.PRESETS.map((p) => drawn(H.presetValues(p.id, dark), `${p.id}, ${dark ? 'dark' : 'light'}`));
    eq(new Set(all).size, H.PRESETS.length, 'no two kinds look the same');
}
for (const end of ['min', 'max']) {
    const values = plain(H.presetValues(H.FIRST, true));
    for (const o of H.OPTIONS)
        if (o[end] !== undefined) values[o.key] = o[end];
    drawn(values, `everything at its ${end}`);
}
ok(H.blurOf({ ...plain(pomme), blur_strength: 0 }).windowBlur === false, 'no blur, no haze');

// ---- what the script says --------------------------------------------------------------
eq(H.progress('loading'), { phase: 'loading', ours: false, problem: '' });
eq(H.progress('ready ours\n'), { phase: 'on', ours: true, problem: '' });
eq(H.progress('ready own'), { phase: 'on', ours: false, problem: '' });
eq([H.progress('waiting').phase, H.progress('missing').phase], ['waiting', 'missing']);
for (const kind of ['version', 'failed', 'crashed', 'hyprland', 'paused Hyprland 0.58 is not supported', 'load no such file', 'load']) {
    const said = H.progress(`problem ${kind}`);
    ok(said.phase === 'problem' && said.problem.length > 20 && !/undefined/.test(said.problem), kind);
}
ok(H.progress('problem load no such file').problem.endsWith('no such file'));
for (const line of ['', 'hello', 'readiness'])
    eq(H.progress(line), null);

console.log(`ok   hyprglass: ${cases} cases`);
