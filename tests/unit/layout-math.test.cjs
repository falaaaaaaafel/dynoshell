#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/layout/LayoutMath.js');
const near = (actual, expected, message) =>
    assert.ok(Math.abs(actual - expected) < 1e-9, `${message}: ${actual} != ${expected}`);

let cases = 0;
const check = (fn) => { fn(); cases++; };

// numberOr / clamp: garbage in, safe number out.
check(() => assert.equal(m.numberOr('12', 0), 12));
check(() => assert.equal(m.numberOr('abc', 7), 7));
check(() => assert.equal(m.numberOr(Infinity, 7), 7));
check(() => assert.equal(m.clamp(5, 0, 10), 5));
check(() => assert.equal(m.clamp(-5, 0, 10), 0));
check(() => assert.equal(m.clamp(50, 0, 10), 10));
check(() => assert.equal(m.clamp(NaN, 2, 10), 2));
check(() => assert.equal(m.clamp(5, 8, 3), 8));        // max below min collapses to min
check(() => assert.equal(m.clamp(5, -4, 10), 5));      // negative minimum is treated as 0

// Concentric radius = parent - inset, never negative, never above half the child.
check(() => assert.equal(m.concentricRadius(20, 6), 14));
check(() => assert.equal(m.concentricRadius(20, 30), 0));
check(() => assert.equal(m.concentricRadius(20, -5), 20));      // negative inset ignored
check(() => assert.equal(m.concentricRadius(20, 0, 10, 100), 5));
check(() => assert.equal(m.concentricRadius('x', 'y'), 0));

// Capsule / pill radii.
check(() => assert.equal(m.capsuleRadius(100, 30), 15));
check(() => assert.equal(m.capsuleRadius(-1, 30), 0));
check(() => assert.equal(m.pillRadius(20, 5), 15));

// Concentric padding stays within [minimum, maximum] and within 25% of the smaller side.
check(() => assert.equal(m.concentricPadding(36, 0, 0.5, 8, 20), 18));
check(() => assert.equal(m.concentricPadding(36, 0, 0.5, 8, 12), 12));
check(() => assert.equal(m.concentricPadding(4, 0, 0.5, 8, 20), 8));
check(() => assert.equal(m.concentricPadding(36, 0, 0.5, 8, 20, 40, 40), 10));

// Optical compensation.
check(() => assert.equal(m.opticalGap(16, 8, 20, 14), 13));
check(() => assert.equal(m.opticalGap(4, 8, 20, 14), 8));
check(() => assert.equal(m.opticalStartCompensation(8, 16), -8));
check(() => near(m.opticalEndCompensation(10, 10), 10 * (1 - Math.PI / 4), 'end compensation (r = pill)'));
check(() => assert.equal(m.opticalEndCompensation(0, 10), 0));
check(() => assert.ok(Number.isFinite(m.opticalEndCompensation(5, 0)), 'zero pill radius must not divide by zero'));

// Full pill geometry follows the documented relationships.
check(() => {
    const g = m.pillGeometry(16, 20, 14, 0.5, 1.0);
    assert.equal(g.verticalPadding, 8);
    assert.equal(g.horizontalPadding, 16);
    assert.equal(g.pillHeight, 20 + 2 * 8);
    assert.equal(g.pillRadius, 8 + 20 / 2);
    assert.equal(g.iconSize, 20);
    assert.equal(g.iconRadius, Math.min(g.pillRadius - g.iconInset, 10));
    assert.equal(g.iconStartCompensation, -8);
});
check(() => {
    const g = m.pillGeometry('bad', 'bad', 'bad');
    for (const [key, value] of Object.entries(g))
        assert.ok(Number.isFinite(value), `pillGeometry.${key} is not finite for invalid input`);
});

console.log(`LayoutMath tests passed (${cases} cases).`);
