#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/IpcRoutes.js');
const names = JSON.parse(JSON.stringify(m.names()));

assert.deepEqual(names.sort(), ['calendar', 'control-centre', 'dashboard', 'input', 'notifications', 'power', 'spotlight', 'weather']);
assert.equal(m.resolvePopup('Spotlight'), 'spotlight');
assert.equal(m.resolvePopup('  POWER '), 'power-management');
assert.equal(m.resolvePopup('calendar'), 'calendar-clock');
assert.equal(m.resolvePopup('input'), 'input-keyboard');
for (const bad of ['', 'nope', 'settings', 'constructor', '__proto__', 'toString', undefined, null])
    assert.equal(m.resolvePopup(bad), '', `resolvePopup(${bad})`);

// Every target id must be one shell.qml actually routes.
const shell = fs.readFileSync(path.join(__dirname, '../../shell.qml'), 'utf8');
for (const name of names) {
    const id = m.resolvePopup(name);
    assert.ok(shell.includes(`"${id}"`), `shell.qml does not mention module id "${id}"`);
}

console.log(`IpcRoutes tests passed (${names.length} popups).`);
