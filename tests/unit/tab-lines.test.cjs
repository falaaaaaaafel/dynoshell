#!/usr/bin/env node
'use strict';

// The tabs of a Settings page on more than one line (R70).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/layout/TabLines.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.deepEqual(plain(m.lines([50, 50, 50], 2, 154)), [3]));
check(() => assert.deepEqual(plain(m.lines([50, 50, 50], 2, 150)), [2, 1]));
check(() => assert.deepEqual(plain(m.lines([], 2, 150)), []));
check(() => assert.deepEqual(plain(m.lines([500, 20], 2, 150)), [1, 1], 'a tab wider than the room stands alone'));

// Fits: exactly its own width, on one line.
check(() => assert.equal(m.balanced([50, 50, 50], 2, 400), 154));
check(() => assert.equal(m.balanced([], 2, 400), 0));

// Does not fit: no more lines than needed, and about the same length each.
const fifteen = [60, 72, 110, 48, 66, 74, 86, 70, 112, 140, 96, 88, 70, 80, 64];
for (const room of [300, 420, 560, 700]) {
    const width = m.balanced(fifteen, 2, room);
    const counts = plain(m.lines(fifteen, 2, width));
    check(() => assert.ok(width <= room, `${width} in ${room}`));
    check(() => assert.equal(counts.length, m.lines(fifteen, 2, room).length));
    check(() => assert.equal(counts.reduce((a, b) => a + b, 0), fifteen.length));
    // One pixel less would need one more line.
    check(() => assert.ok(m.lines(fifteen, 2, width - 1).length > counts.length));
}

console.log(`ok   tab-lines: ${cases} cases`);
