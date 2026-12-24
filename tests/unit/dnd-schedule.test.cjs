#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/DndSchedule.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.parseTime('22:30'), 1350));
check(() => assert.equal(m.parseTime(' 7:05 '), 425));
check(() => assert.equal(m.parseTime('00:00'), 0));
check(() => assert.equal(m.parseTime('23:59'), 1439));
for (const bad of ['', '24:00', '12:60', '1230', 'ab:cd', '12:5', undefined, null, '-1:00'])
    check(() => assert.equal(m.parseTime(bad), -1, `parseTime(${bad})`));

const t = (s) => m.parseTime(s);

// Same-day window [09:00, 17:00)
check(() => assert.equal(m.isActive(t('08:59'), t('09:00'), t('17:00')), false));
check(() => assert.equal(m.isActive(t('09:00'), t('09:00'), t('17:00')), true));
check(() => assert.equal(m.isActive(t('16:59'), t('09:00'), t('17:00')), true));
check(() => assert.equal(m.isActive(t('17:00'), t('09:00'), t('17:00')), false));

// Overnight window [22:00, 07:00)
check(() => assert.equal(m.isActive(t('21:59'), t('22:00'), t('07:00')), false));
check(() => assert.equal(m.isActive(t('22:00'), t('22:00'), t('07:00')), true));
check(() => assert.equal(m.isActive(t('23:59'), t('22:00'), t('07:00')), true));
check(() => assert.equal(m.isActive(t('00:00'), t('22:00'), t('07:00')), true));
check(() => assert.equal(m.isActive(t('06:59'), t('22:00'), t('07:00')), true));
check(() => assert.equal(m.isActive(t('07:00'), t('22:00'), t('07:00')), false));
check(() => assert.equal(m.isActive(t('12:00'), t('22:00'), t('07:00')), false));

// Degenerate input never engages DND.
check(() => assert.equal(m.isActive(600, 600, 600), false));
check(() => assert.equal(m.isActive(600, -1, 700), false));
check(() => assert.equal(m.isActive(600, 500, -1), false));

check(() => assert.equal(m.minutesOfDay(new Date(2026, 11, 18, 13, 7)), 13 * 60 + 7));

// formatTime / normalizeTime: what the Settings page stores for typed text.
check(() => assert.equal(m.formatTime(0), '00:00'));
check(() => assert.equal(m.formatTime(425), '07:05'));
check(() => assert.equal(m.formatTime(1439), '23:59'));
for (const bad of [-1, 1440, 12.5, NaN, Infinity, '600', null, undefined])
    check(() => assert.equal(m.formatTime(bad), '', `formatTime(${bad})`));
check(() => assert.equal(m.normalizeTime('7:00'), '07:00'));
check(() => assert.equal(m.normalizeTime(' 22:30 '), '22:30'));
for (const bad of ['', '24:00', '7', '7:0', 'noon', '12:60'])
    check(() => assert.equal(m.normalizeTime(bad), '', `normalizeTime(${bad})`));

// Every stored time passes the settings file's own check, so it is not
// replaced by the default at the next start.
const schema = load('components/data/ConfigSchema.js').SCHEMA;
for (const key of ['dndScheduleStart', 'dndScheduleEnd']) {
    const pattern = new RegExp(schema.find(entry => entry.k === key).pattern);
    for (let minutes = 0; minutes < 24 * 60; minutes += 7)
        check(() => assert.ok(pattern.test(m.normalizeTime(m.formatTime(minutes).replace(/^0/, ''))), `${key} ${minutes}`));
}

// R75: what the schedule did is marked in Mako itself.
const copy = (v) => JSON.parse(JSON.stringify(v));
assert.deepEqual(copy(m.command('do-not-disturb', true, true)), ['makoctl', 'mode', '-a', 'do-not-disturb', '-a', 'dynoshell-schedule']);
assert.deepEqual(copy(m.command('do-not-disturb', true, false)), ['makoctl', 'mode', '-a', 'do-not-disturb', '-r', 'dynoshell-schedule']);
assert.deepEqual(copy(m.command('do-not-disturb', false, true)), ['makoctl', 'mode', '-r', 'do-not-disturb', '-r', 'dynoshell-schedule']);
assert.deepEqual(copy(m.state('default\ndo-not-disturb\ndynoshell-schedule\n', 'do-not-disturb')), { on: true, bySchedule: true });
assert.deepEqual(copy(m.state('default\ndynoshell-schedule\n', 'do-not-disturb')), { on: false, bySchedule: false });
assert.deepEqual(copy(m.state('', 'do-not-disturb')), { on: false, bySchedule: false });

console.log(`DndSchedule tests passed (${cases} cases).`);
