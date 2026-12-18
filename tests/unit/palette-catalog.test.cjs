#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const palettes = load('components/theme/PaletteCatalog.js');
const hex = /^#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?$/;

let cases = 0;
const check = (fn) => { fn(); cases++; };

// Values created inside the vm context have a different Array/Object prototype,
// so compare plain JSON copies.
const plain = (value) => JSON.parse(JSON.stringify(value));

const themeIds = plain(Object.keys(palettes.accentThemes));

// The Settings list must offer exactly the themes that exist (and nothing else).
check(() => assert.deepEqual(
    plain(palettes.getThemeList()).map(theme => theme.id),
    themeIds
));

// Every theme resolves, in both modes, to the same complete token set of valid colours.
const referenceKeys = plain(Object.keys(palettes.getPalette(themeIds[0], 'dark'))).sort();
for (const id of themeIds) {
    for (const mode of ['dark', 'light']) {
        check(() => {
            const palette = palettes.getPalette(id, mode);
            assert.deepEqual(plain(Object.keys(palette)).sort(), referenceKeys, `${id}/${mode}: token set differs`);
            for (const [key, value] of Object.entries(palette))
                assert.match(String(value), hex, `${id}/${mode}: ${key} = ${value}`);
        });
    }
}

// Dark and light genuinely differ; unknown ids and modes fall back safely.
check(() => assert.notEqual(
    palettes.getPalette('rose', 'dark').primary,
    palettes.getPalette('rose', 'light').primary
));
check(() => assert.deepEqual(plain(palettes.getPalette('nope', 'dark')), plain(palettes.getPalette('pixel-blue', 'dark'))));
check(() => assert.deepEqual(plain(palettes.getPalette('rose', 'weird')), plain(palettes.getPalette('rose', 'dark'))));

// Readability: text-on-colour pairs meet WCAG contrast (4.5:1 for body text, 3:1 floor for
// the accent containers) in every theme and both appearance modes.
const luminance = (hexColour) => {
    const [r, g, b] = [1, 3, 5].map(i => parseInt(hexColour.slice(i, i + 2), 16) / 255)
        .map(c => (c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4));
    return 0.2126 * r + 0.7152 * g + 0.0722 * b;
};
const contrast = (a, b) => {
    const [hi, lo] = [luminance(a), luminance(b)].sort((x, y) => y - x);
    return (hi + 0.05) / (lo + 0.05);
};
const pairs = [['textOnPrimary', 'primary', 4.5], ['textOnPrimaryContainer', 'primaryContainer', 4.5],
               ['textOnSelectedContainer', 'selectedContainer', 4.5]];
for (const id of themeIds) {
    for (const mode of ['dark', 'light']) {
        const palette = palettes.getPalette(id, mode);
        for (const [fg, bg, minimum] of pairs) {
            check(() => {
                const ratio = contrast(palette[fg].slice(0, 7), palette[bg].slice(0, 7));
                assert.ok(ratio >= minimum, `${id}/${mode}: ${fg} on ${bg} is ${ratio.toFixed(2)}:1 (< ${minimum})`);
            });
        }
    }
}

// getPalette returns a fresh object each time (callers may mutate it).
check(() => assert.notEqual(palettes.getPalette('rose', 'dark'), palettes.getPalette('rose', 'dark')));

console.log(`PaletteCatalog tests passed (${cases} cases).`);
