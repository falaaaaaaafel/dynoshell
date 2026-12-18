#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/IdleTransient.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const r = (o) => Object.assign({ volume: 40, muted: false, brightness: 60, volumeAvailable: true, brightnessAvailable: true }, o);

// Level changes
check(() => assert.equal(m.levelChange(null, r({})), ''));
check(() => assert.equal(m.levelChange(r({}), r({})), ''));
check(() => assert.equal(m.levelChange(r({}), r({ volume: 41 })), 'volume'));
check(() => assert.equal(m.levelChange(r({}), r({ muted: true })), 'volume'));
check(() => assert.equal(m.levelChange(r({}), r({ brightness: 70 })), 'brightness'));
check(() => assert.equal(m.levelChange(r({}), r({ volume: 50, brightness: 70 })), 'volume'));
check(() => assert.equal(m.levelChange(r({}), r({ volume: 50, volumeAvailable: false })), ''));
check(() => assert.equal(m.levelChange(r({}), r({ brightness: 5, brightnessAvailable: false })), ''));

check(() => assert.equal(m.levelChange(r({ volumeAvailable: false, volume: 0 }), r({ volume: 42 })), ''));   // tool answered late
check(() => assert.equal(m.levelChange(r({ brightnessAvailable: false }), r({ brightness: 10 })), ''));

// Description
check(() => assert.deepEqual(plain(m.describeLevel('volume', r({ volume: 42 }))), { kind: 'volume', percent: 42, icon: 'volume', label: '42%' }));
check(() => assert.deepEqual(plain(m.describeLevel('volume', r({ volume: 42, muted: true }))), { kind: 'volume', percent: 0, icon: 'volume-muted', label: 'Muted' }));
check(() => assert.equal(m.describeLevel('volume', r({ volume: 0 })).icon, 'volume-muted'));
check(() => assert.deepEqual(plain(m.describeLevel('brightness', r({ brightness: 130 }))), { kind: 'brightness', percent: 100, icon: 'brightness', label: '100%' }));
check(() => assert.equal(m.describeLevel('brightness', r({ brightness: 'x' })).percent, 0));

// Media
const key = m.mediaKey('Song', 'Artist');
check(() => assert.equal(m.mediaKey('', 'A'), ''));
check(() => assert.equal(m.mediaKey(undefined, undefined), ''));
check(() => assert.notEqual(m.mediaKey('A', 'BC'), m.mediaKey('AB', 'C')));
check(() => assert.equal(m.mediaStarted(null, key, true), false));                       // shell start is silent
check(() => assert.equal(m.mediaStarted({ key, playing: true }, key, true), false));     // nothing changed
check(() => assert.equal(m.mediaStarted({ key, playing: true }, m.mediaKey('Next', 'Artist'), true), true));
check(() => assert.equal(m.mediaStarted({ key, playing: false }, key, true), true));     // resumed
check(() => assert.equal(m.mediaStarted({ key, playing: true }, key, false), false));    // paused
check(() => assert.equal(m.mediaStarted({ key, playing: true }, '', true), false));      // player gone

// Mode and geometry
check(() => assert.equal(m.pickMode(true, true), 'hud'));
check(() => assert.equal(m.pickMode(false, true), 'media'));
check(() => assert.equal(m.pickMode(false, false), ''));
const sizes = { hudWidth: 220, pillHeight: 30, mediaWidth: 300, mediaHeight: 54 };
check(() => assert.deepEqual(plain(m.surfaceSize('hud', sizes)), { width: 220, height: 30 }));
check(() => assert.deepEqual(plain(m.surfaceSize('media', sizes)), { width: 300, height: 54 }));
check(() => assert.equal(m.surfaceSize('', sizes), null));

console.log(`IdleTransient tests passed (${cases} cases).`);
