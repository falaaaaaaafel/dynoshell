#!/usr/bin/env node
'use strict';

// Hyprland 0.55 and 0.56 stand still for five seconds after a request of
// exactly 1023 bytes, or a multiple of it (seen in 0.55.4 and 0.56.2).

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const h = load('components/data/HyprEval.js');
const k = load('components/data/Keybindings.js');
let cases = 0;
const check = (fn) => { fn(); cases++; };

for (const text of ['', 'abc', 'é', '€', '😀', 'a é € 😀'])
    check(() => assert.equal(h.byteLength(text), Buffer.byteLength(text)));

for (const blocks of [1, 2, 9])
    for (const letter of ['x', 'é'])
        for (let more = -2; more <= 2; more++) {
            const room = blocks * 1023 + more - '/eval '.length;
            const lua = letter.repeat(Math.floor(room / Buffer.byteLength(letter))).padEnd(room - (letter === 'é' ? Math.floor(room / 2) : 0), 'x');
            const command = h.command(lua);

            check(() => assert.equal(Buffer.byteLength(lua), room));
            check(() => assert.deepEqual([command.length, command[0], command[1]], [3, 'hyprctl', 'eval']));
            check(() => assert.equal(command[2], more === 0 ? lua + ' ' : lua));
            check(() => assert.notEqual(Buffer.byteLength('/eval ' + command[2]) % 1023, 0));
        }

check(() => assert.equal(k.evalCommand('x'.repeat(1017))[2].length, 1018, 'shortcuts too'));

console.log(`ok   hypr-eval: ${cases} cases`);
