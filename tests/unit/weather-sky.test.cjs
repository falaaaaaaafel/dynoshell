#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const sky = load('components/theme/WeatherSky.js', { Oklch: 'components/theme/Oklch.js' });
const ok = load('components/theme/Oklch.js');

let cases = 0;
const check = (fn) => { fn(); cases++; };

// Every WMO code lands on one sky kind (the same groups as the condition text).
const groups = { clear: [0], partly: [1, 2], cloudy: [3], fog: [45, 48],
                 rain: [51, 53, 55, 56, 57, 61, 63, 65, 66, 67, 80, 81, 82],
                 snow: [71, 73, 75, 77, 85, 86], storm: [95, 96, 99] };
for (const [k, codes] of Object.entries(groups))
    for (const c of codes) check(() => assert.equal(sky.kind(c), k, `code ${c}`));
check(() => assert.equal(sky.kind(undefined), 'partly'));
check(() => assert.equal(sky.kind('x'), 'partly'));
check(() => assert.equal(sky.kind(42), 'partly'));

const hex = /^#[0-9a-f]{6}$/i;
for (const k of sky.KINDS) {
    const code = groups[k][0];
    for (const day of [true, false]) {
        const s = sky.sky(code, day);
        check(() => {
            assert.equal(s.kind, k);
            assert.ok(hex.test(s.top) && hex.test(s.bottom), `${k} ${day} colours`);
            // A sky: the top is darker than the bottom (light comes from the horizon).
            assert.ok(ok.toOklch(s.top).l < ok.toOklch(s.bottom).l, `${k} ${day} top darker`);
            // Night is darker than day.
            if (!day) assert.ok(ok.toOklch(s.bottom).l < ok.toOklch(sky.sky(code, true).bottom).l, `${k} night darker`);
        });
        check(() => {
            // White text over the sky with the computed shade reads at 4.5:1 or better.
            for (const c of [s.top, s.bottom])
                assert.ok(ok.contrast('#ffffff', ok.mix(c, '#000000', s.scrim)) >= 4.5, `${k} ${day} contrast`);
            assert.ok(s.scrim >= 0 && s.scrim <= 0.9);
            // ... and over every haze band at its strongest.
            for (const b of s.haze)
                for (const c of [s.top, s.bottom])
                    assert.ok(ok.contrast('#ffffff', ok.mix(ok.mix(c, b.color, b.alpha), '#000000', s.scrim)) >= 4.5,
                              `${k} ${day} contrast over haze`);
        });
        check(() => {
            const g = s.glow;
            assert.ok(hex.test(g.color) && g.alpha > 0 && g.alpha <= 1 && g.size > 0 && g.size < 1);
            for (const b of s.haze) assert.ok(hex.test(b.color) && b.alpha > 0 && b.alpha <= 1 && b.w > 0 && b.h > 0);
        });
    }
}
check(() => assert.equal(sky.sky(0, true).haze.length, 0));         // a clear sky has no haze
check(() => assert.equal(sky.sky(0, true).texture, 'none'));
check(() => assert.equal(sky.sky(61, true).texture, 'rain'));
check(() => assert.equal(sky.sky(95, false).texture, 'rain'));
check(() => assert.equal(sky.sky(71, true).texture, 'snow'));
// The texture is the same every time (no flicker between openings) and stays small.
check(() => assert.deepEqual(sky.texture('rain', 30), sky.texture('rain', 30)));
check(() => assert.equal(sky.texture('rain', 500).length, 120));
check(() => assert.equal(sky.texture('clear', 30).length, 0));
check(() => {
    for (const t of sky.texture('rain', 60)) assert.ok(t.alpha <= 0.3 && t.length >= 8 && t.length <= 18);
    for (const t of sky.texture('snow', 60)) assert.ok(t.size >= 1.5 && t.size <= 4 && t.x >= 0 && t.x <= 1);
});
check(() => { const r = sky.seeded(5); const a = [r(), r(), r()]; for (const v of a) assert.ok(v >= 0 && v < 1); });

console.log(`WeatherSky tests passed (${cases} cases).`);
