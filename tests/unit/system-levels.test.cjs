#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/SystemLevels.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

check(() => assert.deepEqual(plain(m.parseVolume('Volume: 0.45\n')), { percent: 45, muted: false }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 0.45 [MUTED]')), { percent: 45, muted: true }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 1.00')), { percent: 100, muted: false }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 1.20')), { percent: 100, muted: false }));   // boost capped
check(() => assert.deepEqual(plain(m.parseVolume('Volume: 0.00')), { percent: 0, muted: false }));
check(() => assert.deepEqual(plain(m.parseVolume('Volume: .5')), { percent: 50, muted: false }));
check(() => assert.equal(m.parseVolume(''), null));
check(() => assert.equal(m.parseVolume(undefined), null));
check(() => assert.equal(m.parseVolume('Could not connect to PipeWire'), null));

check(() => assert.equal(m.parseBrightness('intel_backlight,backlight,4800,50%,9600\n'), 50));
check(() => assert.equal(m.parseBrightness('amdgpu_bl1,backlight,255,100%,255'), 100));
check(() => assert.equal(m.parseBrightness('\nx,leds,0,0%,1\ny,backlight,5,12%,40'), 0));  // first device wins
check(() => assert.equal(m.parseBrightness(''), null));
check(() => assert.equal(m.parseBrightness('No devices found'), null));
check(() => assert.equal(m.parseBrightness('a,b,c'), null));

check(() => assert.deepEqual(plain(m.volumeSetCommand(45)), ['wpctl', 'set-volume', '-l', '1.0', '@DEFAULT_AUDIO_SINK@', '0.45']));
check(() => assert.equal(m.volumeSetCommand(250)[5], '1.00'));
check(() => assert.equal(m.volumeSetCommand(-3)[5], '0.00'));
check(() => assert.equal(m.volumeSetCommand('x')[5], '0.00'));
check(() => assert.deepEqual(plain(m.brightnessSetCommand(60)), ['brightnessctl', 'set', '60%']));
check(() => assert.equal(m.brightnessSetCommand(0)[2], `${m.MINIMUM_BRIGHTNESS}%`));   // never fully dark
check(() => assert.equal(m.brightnessSetCommand(1000)[2], '100%'));

console.log(`SystemLevels tests passed (${cases} cases).`);
