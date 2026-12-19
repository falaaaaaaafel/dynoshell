#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/ClockFormat.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.equal(m.timeFormat('.'), 'HH.mm'));
check(() => assert.equal(m.timeFormat(':'), 'HH:mm'));

// Anything else is the default dot, never put into a format string.
for (const odd of ['', ' ', '-', '::', '..', 'mm', "'", '\\', 'HH', undefined, null, 5, {}, [], '.:'])
    check(() => assert.equal(m.timeFormat(odd), 'HH.mm', `odd value ${JSON.stringify(odd)}`));

check(() => assert.equal(m.normalizeSeparator(':'), ':'));
check(() => assert.equal(m.normalizeSeparator('x'), '.'));
check(() => assert.equal(m.example('.'), '12.15'));
check(() => assert.equal(m.example(':'), '12:15'));
check(() => assert.equal(m.example('nope'), '12.15'));
check(() => assert.deepEqual(plain(m.SEPARATORS), ['.', ':']));
check(() => assert.equal(m.DEFAULT_SEPARATOR, '.'));

console.log(`ok   clock-format: ${cases} cases`);
