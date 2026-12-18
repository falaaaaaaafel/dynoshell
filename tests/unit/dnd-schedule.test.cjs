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

console.log(`DndSchedule tests passed (${cases} cases).`);
