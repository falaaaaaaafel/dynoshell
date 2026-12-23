#!/usr/bin/env node
'use strict';

// Settings > Windows against Hyprland itself: the option table is compared
// with the options of the three released Hyprland series DynoShell supports
// (fixtures/hyprland-options.json, taken from ConfigValues.cpp of each tag),
// and the reader with a real `hyprctl descriptions` answer of 0.57.2.

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/WindowOptions.js');
const s = load('components/data/InputSettings.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const versions = JSON.parse(fs.readFileSync(path.join(__dirname, 'fixtures/hyprland-options.json'), 'utf8'));
const answer = fs.readFileSync(path.join(__dirname, 'fixtures/hyprctl-descriptions-0.57.2.txt'), 'utf8');
const series = { '0.55': '0.55.0', '0.56': '0.56.2', '0.57': '0.57.2' };
const newest = versions['0.57.2'];

// What `hyprctl descriptions` would say for a whole version (default values).
const infoOf = (version) => Object.fromEntries(Object.entries(versions[version]).map(([name, [, min, max]]) =>
    [name, { type: '', value: undefined, def: undefined, min, max }]));

// ---- the table against Hyprland ---------------------------------------------
const KINDS = { bool: ['bool'], int: ['int', 'cssgap', 'fontweight'], real: ['float'], choice: ['string'] };
for (const o of m.OPTIONS) {
    const real = newest[o.hypr];
    check(() => assert.ok(real, `${o.key}: ${o.hypr} is an option of Hyprland 0.57.2`));
    check(() => assert.ok(KINDS[o.type].includes(real[0]), `${o.key}: ${o.type} fits Hyprland's ${real[0]}`));

    // `since` is right: absent before, present from then on.
    for (const [serie, version] of Object.entries(series)) {
        const expected = !o.since || Number(serie.slice(2)) >= Number(o.since.slice(2));
        check(() => assert.equal(versions[version][o.hypr] !== undefined, expected, `${o.key}: in ${version}`));
    }

    if (o.type === 'int' || o.type === 'real') {
        check(() => assert.ok(real[1] === null || o.min >= real[1], `${o.key}: smallest value ${o.min} is allowed (${real[1]})`));
        check(() => assert.ok(real[2] === null || o.max <= real[2], `${o.key}: largest value ${o.max} is allowed (${real[2]})`));
        // Nothing of Hyprland's range is left out (R70: rounding stopped at 20).
        if (o.type === 'int' && real[2] !== null)
            check(() => assert.equal(o.max, real[2], `${o.key}: reaches Hyprland's maximum`));
    }

    // The written range never leaves what an older version accepts.
    for (const version of Object.values(series)) {
        const old = versions[version][o.hypr];
        if (!old || o.type === 'bool' || o.type === 'choice') continue;
        const range = m.limits(o, infoOf(version));
        check(() => assert.ok((old[1] === null || range.min >= old[1]) && (old[2] === null || range.max <= old[2]),
            `${o.key}: ${JSON.stringify(range)} fits ${version}`));
    }
}

check(() => assert.deepEqual(plain(m.pathOf('general:col.active_border')), ['general', 'col', 'active_border']));

// ---- reading `hyprctl descriptions` ------------------------------------------
const info = m.parseDescriptions(answer);
check(() => assert.throws(() => JSON.parse(answer), 'the real answer is not valid JSON (an unescaped backslash)'));
check(() => assert.deepEqual(plain(info['decoration:rounding']), { type: 'number', value: 33, def: 0, min: 0, max: 100 }));
check(() => assert.deepEqual(plain(info['decoration:blur:enabled']), { type: 'bool', value: false, def: true, min: null, max: null }));
check(() => assert.equal(info['misc:swallow_regex'].value, '^(foo\\.bar)$'));
check(() => assert.equal(info['misc:swallow_exception_regex'].value, '', '[[EMPTY]] is no text'));
check(() => assert.deepEqual(plain(info['decoration:shadow:offset'].value), [0, 0]));
check(() => assert.equal(info['decoration:shadow:color'].value, 'ee1a1a1a 0deg'));
check(() => assert.equal(info['general:gaps_in'].value, '7 7 7 7'));
check(() => assert.equal(Object.keys(info).length, 19));
check(() => assert.equal(m.currentValues(info)['general:border_size'], 3));
for (const bad of ['', null, undefined, 'unknown request', '[]', '{"name": 5}'])
    check(() => assert.equal(m.parseDescriptions(bad), null));
check(() => assert.deepEqual(plain(m.parseDescriptions('  "name": "a:b",\n  "current": "say "hi", ok",\n')), {
    'a:b': { type: 'text', value: 'say "hi", ok', min: null, max: null } }));

check(() => assert.equal(m.firstNumber('12 4 12 4'), 12));
check(() => assert.equal(m.firstNumber(8.5), 8.5));
check(() => assert.ok(Number.isNaN(m.firstNumber('')) && Number.isNaN(m.firstNumber(undefined))));

// ---- support and limits ------------------------------------------------------
const rounding = m.option('rounding');
check(() => assert.deepEqual(plain(m.limits(rounding, infoOf('0.55.0'))), { min: 0, max: 20 }));
check(() => assert.deepEqual(plain(m.limits(rounding, infoOf('0.57.2'))), { min: 0, max: 100 }));
check(() => assert.deepEqual(plain(m.limits(rounding, null)), { min: 0, max: 100 }));
check(() => assert.equal(m.supported(rounding, null), true));
check(() => assert.equal(m.supported(rounding, {}), false));
check(() => assert.equal(m.supported({ hypr: 'x:y', since: '0.57' }, null), false, 'unknown Hyprland: only what every version has'));
check(() => assert.equal(m.supported(null, info), false));
const gaps = m.option('gapsIn');
check(() => assert.equal(m.sliderMax(gaps, info, 7), 60));
check(() => assert.equal(m.sliderMax(gaps, info, 180), 180, 'a larger value of the own config still fits the slider'));
check(() => assert.equal(m.sliderMax(rounding, infoOf('0.55.0'), 5), 20));

// ---- the controls show what Hyprland has (R70) ---------------------------------
const real = s.effective({}, m.currentValues(info));
check(() => assert.equal(real.windowBlur, false, 'blur is off in Hyprland, so the switch is off'));
check(() => assert.equal(real.windowShadow, false));
check(() => assert.equal(real.rounding, 33));
check(() => assert.equal(real.gapsIn, 7));
check(() => assert.equal(s.effective({}, { 'general:layout': 'scrolling' }).windowLayout, 'scrolling'));
check(() => assert.equal(s.effective({}, { 'general:layout': 'lua:spiral' }).windowLayout, 'lua:spiral', 'a Lua layout is shown by its name'));
check(() => assert.equal(s.effective({}, { 'master:new_status': 'odd' }).masterNewStatus, 'slave'));

// ---- what is written fits the running Hyprland ---------------------------------
check(() => assert.equal(s.configLua({ rounding: 45 }, null, infoOf('0.57.2')), 'hl.config({ decoration = { rounding = 45 } })'));
check(() => assert.equal(s.configLua({ rounding: 45 }, null, infoOf('0.55.0')), 'hl.config({ decoration = { rounding = 20 } })'));
check(() => assert.equal(s.configLua({ rounding: 45, repeatRate: 30 }, null, { 'general:gaps_in': info['general:gaps_in'] }),
    'hl.config({ input = { repeat_rate = 30 } })', 'an option this Hyprland does not have is left out'));

// The reader's two answers in one text: a line per getoption name, then the descriptions.
check(() => {
    const read = s.parseReading('{"int":30}\n{"str":"caps:escape"}\n' + s.DESCRIPTIONS_MARK + '\n' + answer, ['input:repeat_rate', 'input:kb_options']);
    assert.equal(read.values['input:repeat_rate'], 30);
    assert.equal(read.values['input:kb_options'], 'caps:escape');
    assert.equal(read.values['decoration:rounding'], 33);
    assert.equal(read.info['decoration:rounding'].max, 100);
});
check(() => {
    const read = s.parseReading('{"int":30}\n', ['input:repeat_rate']);
    assert.deepEqual(plain(read), { values: { 'input:repeat_rate': 30 }, info: null });
});

console.log(`ok   window-options: ${cases} cases`);
