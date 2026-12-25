#!/usr/bin/env node
'use strict';

// Settings > Liquid Glass (R79): what is stored, and above all what is sent to Hyprland in the place of
// Window Look while it is on, in every order of Liquid glass, its rest, Gaming and Power saver.

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const L = load('components/data/LiquidGlass.js');
const I = load('components/data/InputSettings.js');
const M = load('components/data/WindowModes.js');
const W = load('components/data/WindowOptions.js');
const R = load('components/data/WindowRules.js');
const S = load('components/data/WindowStyles.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };
const eq = (a, b, words) => check(() => assert.deepEqual(plain(a), plain(b), words));
const ok = (v, words) => check(() => assert.ok(v, words));

const on = (more) => L.parse(JSON.stringify(Object.assign({ on: true }, more)));
const off = L.parse('{}');

// ---- what it takes over ----------------------------------------------------------------
for (const key of ['gapsIn', 'rounding', 'activeOpacity', 'dimInactive', 'borderActive', 'windowShadow', 'windowGlow', 'blurKind', 'acrylicTint'])
    ok(L.KEYS.includes(key), `${key} is taken over`);
for (const key of ['windowLayout', 'blurPopups', 'blurOptimise', 'dimModal', 'groupBorderActive', 'windowAnimation', 'animations', 'repeatRate'])
    ok(!L.KEYS.includes(key), `${key} stays the person's`);
for (const key of Object.keys(L.DEFAULTS))
    eq(W.clean(W.option(key), L.DEFAULTS[key]), L.DEFAULTS[key], `${key}: its default is valid`);
for (const key of L.GLASS)
    ok(key in L.DEFAULTS && W.option(key), `${key} has a default and a row`);
eq(new Set(L.GLASS).size, L.GLASS.length);
eq([L.DEFAULTS.blurKind, L.DEFAULTS.windowBlur, L.DEFAULTS.activeOpacity], [8, true, 0.84]);
// Every row the Glass tab shows does something.
for (const key of L.GLASS)
    ok(W.inUse(W.option(key), L.DEFAULTS), `${key} counts for this glass`);

// ---- reading and changing ----------------------------------------------------------------
for (const junk of ['', 'x', '[]', 'null', '7', '{"look":[]}', '{"on":"yes"}', '{"look":{"rounding":"a","nope":1,"blurKind":3,"windowBlur":false,"jarFill":0.2}}', '{"turning":{"windowsIn":{"on":true}}}'])
    eq(L.serialize(L.parse(junk)), '{}', `junk: ${junk}`);
eq(L.parse(undefined).on, false);
let text = L.withFlag('{}', 'on', true);
eq(text, '{"on":true}');
text = L.withValue(text, 'rounding', 12);
eq(JSON.parse(text), { on: true, look: { rounding: 12 } });
eq(L.withValue(text, 'rounding', 'wide'), text, 'an invalid value changes nothing');
eq(L.withValue(text, 'blurKind', 3), text, 'the kind of glass is fixed');
eq(L.withValue(text, 'repeatRate', 3), text);
eq(L.withValue(text, 'rounding', undefined), '{"on":true}');
eq(L.withValue(text, 'rounding', L.DEFAULTS.rounding), '{"on":true}', 'the default is not stored');
eq(L.without(text, ['rounding']), '{"on":true}');
eq([L.changed(L.parse(text), ['rounding', 'gapsIn']), L.changed(L.parse(text), ['gapsIn'])], [1, 0]);
const turn = L.withTurning(text, { borderangle: { on: true, speed: 40, curve: 'linear', style: 'loop' }, windowsIn: { on: false } });
eq(Object.keys(JSON.parse(turn).turning), ['borderangle']);
eq(L.changed(L.parse(turn), [], ['borderangle', 'glowangle']), 1);
eq(L.without(turn, [], ['borderangle']), text);
eq(L.serialize(L.parse(turn)), turn, 'the same text again');

// ---- ready-made glass ----------------------------------------------------------------
eq(L.currentLook(off), 'regular');
for (const look of L.LOOKS) {
    for (const key of Object.keys(look.values)) {
        ok(L.GLASS.includes(key), `${look.id}: ${key} is about the glass`);
        eq(W.clean(W.option(key), look.values[key]), look.values[key], `${look.id}: ${key} is valid`);
        ok(JSON.stringify(look.values[key]) !== JSON.stringify(L.DEFAULTS[key]), `${look.id}: ${key} differs from the default`);
    }
    const put = L.withLook('{"on":true,"look":{"rounding":12,"blurNoise":0.2}}', look.id);
    eq(L.currentLook(L.parse(put)), look.id);
    eq([L.parse(put).look.rounding, L.parse(put).look.blurNoise], [12, undefined], 'corners stay, the rest of the glass goes');
    eq(L.lookWith(L.parse('{"look":{"rounding":12}}'), look.id).rounding, 12);
}
eq(L.currentLook(on({ look: { acrylicClarity: 0.31 } })), '');
eq(L.withLook(text, 'nope'), text);

// ---- what is sent ----------------------------------------------------------------------
const mine = I.parse(JSON.stringify({
    repeatRate: 30, gapsIn: 3, gapsOutTop: 40, rounding: 31, activeOpacity: 0.93, blurKind: 0, blurVibrancy: 1, auroraSpeed: 4, blurPopups: true, windowLayout: 'master',
    animations: { borderangle: { on: true, speed: 60, curve: 'linear', style: 'loop' }, windowsIn: { on: true, speed: 5, curve: 'linear', style: 'slide' } },
    windowRules: [{ match: { app: 'mpv' }, set: { noGlass: true, opacityUnfocused: 50 } }, { match: { app: 'kitty' }, set: { opacity: 80 } }, { match: { app: 'gimp' }, set: { noGlass: true } }]
}));
const before = JSON.stringify(mine);

ok(L.laid(mine, off) === mine, 'off: exactly the person\'s own');
const sent = L.laid(mine, on({ look: { gapsIn: 9 } }));
eq(JSON.stringify(mine), before, 'the person\'s options are not touched');
eq([sent.repeatRate, sent.blurPopups, sent.windowLayout], [30, true, 'master'], 'what is no look stays');
eq([sent.gapsIn, sent.rounding, sent.activeOpacity, sent.blurKind, sent.blurVibrancy], [9, 26, 0.84, 8, 0.35]);
ok(!('gapsOutTop' in sent) && !('auroraSpeed' in sent), 'nothing of Window Look is left');
eq(Object.keys(sent.animations), ['windowsIn'], 'its border does not turn');
eq(Object.keys(L.laid(mine, L.parse(turn)).animations).sort(), ['borderangle', 'windowsIn']);
ok(!('animations' in L.laid({ animations: { borderangle: mine.animations.borderangle } }, on())));
for (const key of L.KEYS)
    ok(!(key in sent) || key in L.DEFAULTS, `${key}: only what Liquid glass knows`);
eq(I.serialize(I.parse(I.serialize(sent))), I.serialize(sent), 'what is sent is valid');
eq(L.laid(undefined, on()).rounding, 26);

// Solid apps: one place (App Rules), and only while it is on.
eq(sent.windowRules[0].set, { opacity: 100, opacityExact: true, opaque: true, noAlpha: true });
eq(sent.windowRules[1], mine.windowRules[1]);
const lines = R.rulesLua('window', sent.windowRules, null, {});
eq(lines.length, 3);
ok(/opacity = "1 override 1 override 1 override"/.test(lines[0]) && /opaque = true/.test(lines[0]) && /force_rgbx = true/.test(lines[0]), lines[0]);
const usual = R.rulesLua('window', mine.windowRules, null, {});
ok(!usual.join().includes('opaque'), 'off: such a rule does nothing by itself');
eq(usual.length, 2);

let rules = L.withApp([], 'mpv', 'solid');
eq(rules, [{ match: { app: 'mpv' }, set: { noGlass: true } }]);
eq([L.appChoice(rules, 'mpv'), L.appChoice(rules, 'vlc'), L.appChoice(undefined, 'vlc')], ['solid', 'glass', 'glass']);
eq(L.solidApps(rules), ['mpv']);
eq(L.withApp(rules, 'mpv', 'glass'), []);
eq(L.withApp([{ match: { app: 'mpv' }, set: { pin: true, mode: 'float' } }], 'mpv', 'solid')[0].set, { mode: 'float', pin: true, noGlass: true }, 'beside what its rule says');
eq(L.withApp([{ match: { app: 'mpv' }, set: { mode: 'float', noGlass: true } }], 'mpv', 'glass')[0].set, { mode: 'float' });

// Turning it on or off drops what only the other one had: Hyprland has to reload for that.
ok(I.needsReload(mine, sent) && I.needsReload(sent, mine));
ok(!I.needsReload(sent, L.laid(mine, on({ look: { gapsIn: 12 } }))), 'a slider does not reload');

// ---- in every order --------------------------------------------------------------------
// A small Hyprland: what the Lua of InputOptionsManager.writeAndEval and sendMode does to its options.
const HYPR = (o) => o.hypr.replace(/^general:col\./, 'general:col.').replace(/:/g, '.');
const watched = ['rounding', 'activeOpacity', 'inactiveOpacity', 'fullscreenOpacity', 'windowBlur', 'blurKind', 'windowShadow', 'dimInactive'];
const config = Object.fromEntries(watched.map((k) => [HYPR(W.option(k)), W.option(k).def]));

class Hypr {
    constructor() { this.now = { ...config }; this.kept = null; }
    off() { if (this.kept) { Object.assign(this.now, this.kept); this.kept = null; } }
    lay(over) { this.off(); if (Object.keys(over).length === 0) return; this.kept = {}; for (const k of Object.keys(over)) if (k in this.now) { this.kept[k] = this.now[k]; this.now[k] = over[k]; } }
    options(values) { for (const k of watched) if (k in values) this.now[HYPR(W.option(k))] = values[k]; }
}

const person = I.parse('{"rounding":31,"activeOpacity":0.93,"windowShadow":true,"dimInactive":true}');
const gaming = M.overrides({ gaming: {} }, [{ id: 'gaming' }]);
const solidGaming = M.overrides({ gaming: { solid: true, blur: false } }, [{ id: 'gaming' }]);
const wantedNow = (state) => {
    const laid = LAID[state.liquid];
    const out = { ...config };
    for (const k of watched) if (k in laid) out[HYPR(W.option(k))] = laid[k];
    const over = L.overrides(STATE[state.liquid], state.rest, state.mode);
    for (const k of Object.keys(over)) if (k in out) out[k] = over[k];
    return out;
};

const MOVES = {
    liquid: (s) => { s.liquid = !s.liquid; }, rest: (s) => { s.rest = !s.rest; },
    gaming: (s) => { s.mode = s.mode === gaming ? {} : gaming; }, solid: (s) => { s.mode = s.mode === solidGaming ? {} : solidGaming; }, reload: () => {}
};

function step(hypr, state, move, modeFirst) {
    MOVES[move](state);
    const next = LAID[state.liquid];
    const over = L.overrides(STATE[state.liquid], state.rest, state.mode);
    // The layer may be sent before the options are (sendMode), with the old options still there.
    if (modeFirst) hypr.lay(over);
    if (move === 'reload' || move === 'liquid' && RELOADS[state.liquid]) { hypr.now = { ...config }; hypr.kept = null; }
    hypr.off();
    hypr.options(next);
    hypr.lay(over);
}

// Two states each: made once, as the walks below ask for them many thousand times.
const STATE = { true: on(), false: off };
const LAID = { true: L.laid(person, STATE.true), false: L.laid(person, STATE.false) };
const RELOADS = { true: I.needsReload(LAID.false, LAID.true), false: I.needsReload(LAID.true, LAID.false) };

const names = Object.keys(MOVES);
let walks = 0;
for (let n = 0; n < names.length ** 5; n++) {
    for (const modeFirst of [false, true]) {
        const hypr = new Hypr();
        const state = { liquid: false, rest: false, mode: {} };
        hypr.options(person);
        const path = [];
        for (let i = 0, left = n; i < 5; i++, left = Math.floor(left / names.length)) {
            path.push(names[left % names.length]);
            step(hypr, state, path[i], modeFirst);
            assert.deepEqual(hypr.now, wantedNow(state), `${path.join(' > ')}${modeFirst ? ' (layer first)' : ''}`);
        }
        // Everything ends: exactly the person's own look again.
        for (const move of [state.mode === gaming ? 'gaming' : state.mode === solidGaming ? 'solid' : null, state.rest ? 'rest' : null, state.liquid ? 'liquid' : null].filter(Boolean))
            step(hypr, state, move, modeFirst);
        assert.deepEqual(hypr.now, wantedNow({ liquid: false, rest: false, mode: {} }), `${path.join(' > ')}: back`);
        walks++;
    }
}
cases += walks;

// The rest: only while Liquid glass is on, together with a mode, and in one layer.
eq(L.overrides(off, true, {}), {});
eq(L.overrides(off, true, gaming), gaming);
eq(L.overrides(on(), false, {}), {});
eq(L.overrides(on(), true, {}), L.REST);
eq(L.overrides(on(), false, gaming), Object.assign({}, gaming, L.REST), 'Gaming turned blur off: windows are solid');
eq(L.overrides(on(), false, solidGaming), solidGaming);
for (const name of Object.keys(L.REST))
    ok(W.OPTIONS.some((o) => o.hypr === name.replace(/\./g, ':')), `${name} is an option of Hyprland`);
ok(S.STYLES.some((s) => s.id === 'liquid'));

// ---- with the HyprGlass plugin -----------------------------------------------------------
const H = load('components/data/HyprGlass.js');

// Kept: a preset, the changes over it, and the person's own glass to come back to.
eq([off.pane.preset, off.own, off.builtin], ['pomme', null, false]);
eq(L.withPreset('{"on":true}', 'pomme'), '{"on":true}', 'the first preset is not stored');
let glass = L.withPreset('{"on":true}', 'glass');
eq(JSON.parse(glass), { on: true, pane: { preset: 'glass' } });
eq(L.withPreset(glass, 'nope'), glass);
eq([L.currentPreset(L.parse(glass)), L.currentPreset(off)], ['glass', 'pomme']);
glass = L.withPaneValue(glass, 'blur_strength', 3, true);
eq(JSON.parse(glass), { on: true, pane: { preset: 'glass', all: { blur_strength: 3 } } });
eq(L.currentPreset(L.parse(glass)), 'own');
const put = L.withPreset(glass, 'clear');
eq(JSON.parse(put), { on: true, pane: { preset: 'clear' }, own: { preset: 'glass', all: { blur_strength: 3 } } }, 'a preset over it: the person\'s is kept');
eq(JSON.parse(L.withPreset(put, 'subtle')).own, JSON.parse(put).own, 'and stays through more of them');
eq(JSON.parse(L.withPreset(put, 'own')).pane, JSON.parse(glass).pane, 'and comes back');
eq(L.serialize(L.parse(put)), put, 'the same text again');
eq(L.withPreset('{"on":true}', 'own'), '{"on":true}', 'nothing to come back to');
eq(JSON.parse(L.withoutPane(glass, ['blur_strength'])), { on: true, pane: { preset: 'glass' } });
eq(L.parse('{"own":{"preset":"glass"}}').own, null, 'a preset as it is, is nobody\'s own');
for (const junk of ['{"pane":7}', '{"pane":{"preset":"x"}}', '{"own":[]}', '{"own":"x"}', '{"builtin":1}'])
    eq(L.serialize(L.parse(junk)), '{}', `junk: ${junk}`);

// Sent: the look beside the glass, and a plain blur for the title bars.
const plugged = on({ look: { gapsIn: 9, activeOpacity: 0.7, blurSize: 17, acrylicClarity: 0.1 } });
const beside = L.laid(mine, plugged, true);
eq([beside.gapsIn, beside.activeOpacity, beside.rounding, beside.repeatRate], [9, 0.7, 26, 30], 'gaps, corners and see-through windows are the same');
eq([beside.windowBlur, beside.blurKind, beside.blurSize, beside.acrylicClarity], [true, 0, L.DEFAULTS.blurSize, L.DEFAULTS.acrylicClarity], 'the other glass does not count');
eq(I.serialize(I.parse(I.serialize(beside))), I.serialize(beside), 'what is sent is valid');
ok(!I.needsReload(L.laid(mine, plugged), beside) && !I.needsReload(beside, L.laid(mine, plugged)), 'from one glass to the other without a reload');
ok(L.laid(mine, off, true) === mine);

// HyprGlass turns shadows on: none is one that cannot be seen.
const bare = L.laid(mine, on({ look: { windowShadow: false } }), true);
eq([bare.windowShadow, bare.shadowRange, bare.shadowColours.colours], [true, 0, ['#000000/0']]);
for (const key of Object.keys(L.NO_SHADOW))
    eq(W.clean(W.option(key), L.NO_SHADOW[key]), L.NO_SHADOW[key], `${key} is valid`);
eq(L.laid(mine, on({ look: { windowShadow: false } })).windowShadow, false, 'without the plugin it is simply off');

// Modes and the rest: HyprGlass itself is turned off, in the same layer.
eq(L.overrides(on(), true, {}, true), Object.assign({ 'plugin.hyprglass.enabled': false }, L.REST));
eq(L.overrides(on(), false, {}, true), {});
eq(L.overrides(on(), false, gaming, true), Object.assign({ 'plugin.hyprglass.enabled': false }, gaming, L.REST));
const calm = L.overrides(on(), false, solidGaming, true);
ok(!('decoration.shadow.enabled' in calm) && calm['decoration.shadow.range'] === 0 && calm['decoration.active_opacity'] === 1, 'the glass goes on, so does what it needs');
eq(L.overrides(off, true, solidGaming, true), solidGaming, 'only while it is on');
for (const name of Object.keys(L.FAINT))
    ok(W.OPTIONS.some((o) => o.hypr === name.replace(/\./g, ':')), `${name} is an option of Hyprland`);

// Solid apps get the plugin's own tag, one line for each rule, with the rule's number.
const tagged = L.pluginLua(plugged, mine.windowRules.concat({ match: { app: 'off' }, set: { noGlass: true }, off: true }), true, {}).filter((l) => l.includes('window_rule'));
eq(tagged, ['hl.window_rule({ name = "dynoshell-solid-1", match = { class = "^(mpv)$" }, tag = "+hyprglass_disabled" })', 'hl.window_rule({ name = "dynoshell-solid-3", match = { class = "^(gimp)$" }, tag = "+hyprglass_disabled" })']);
const ruled = (rules) => L.laid({ windowRules: rules }, on(), true);
const [a, b, c] = [{ match: { app: 'a' }, set: { noGlass: true } }, { match: { app: 'b' }, set: { noGlass: true } }, { match: { app: 'c' }, set: { pin: true } }];
ok(I.needsReload(ruled([a, b]), ruled([b])) && I.needsReload(ruled([a, c]), ruled([c, a])) && I.needsReload(ruled([a, c]), ruled([c])), 'a tag that goes needs a reload');
ok(!I.needsReload(ruled([a]), ruled([a, b])), 'one that comes does not');
ok(L.pluginLua(L.parse(glass), [], false, {}).join('\n').includes('blur_strength = 3'));

console.log(`ok   liquid-glass: ${cases} cases`);
