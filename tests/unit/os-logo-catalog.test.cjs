#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const root = path.join(__dirname, '../..');
const catalog = load('components/data/OsLogoCatalog.js');

// Ids are unique and file-name safe.
const ids = catalog.entries.map(entry => entry.id);
assert.equal(new Set(ids).size, ids.length, 'duplicate logo ids');
for (const id of ids)
    assert.match(id, /^[a-z0-9][a-z0-9-]*$/, `unsafe logo id: ${id}`);

// The default exists, and every entry points at a real file.
assert.ok(catalog.getById(catalog.DEFAULT_ID), 'DEFAULT_ID is not in the catalog');
for (const entry of catalog.entries) {
    assert.ok(entry.label && entry.label.length > 0, `${entry.id}: empty label`);
    assert.ok(
        fs.existsSync(path.join(root, entry.source)),
        `${entry.id}: missing file ${entry.source}`
    );
}

// No logo file exists without a catalog row.
const onDisk = fs
    .readdirSync(path.join(root, 'assets/os-logos'))
    .filter(name => name.endsWith('.svg'))
    .map(name => name.slice(0, -4))
    .sort();
assert.deepEqual(onDisk, [...ids].sort(), 'assets/os-logos and OsLogoCatalog.rows differ');

// Lookup behaviour, including fallbacks for unknown / malformed ids.
assert.equal(catalog.sourceFor('fedora'), 'assets/os-logos/fedora.svg');
assert.equal(catalog.sourceFor('does-not-exist'), `assets/os-logos/${catalog.DEFAULT_ID}.svg`);
assert.equal(catalog.sourceFor(undefined), `assets/os-logos/${catalog.DEFAULT_ID}.svg`);
assert.equal(catalog.sourceFor(null), `assets/os-logos/${catalog.DEFAULT_ID}.svg`);
assert.equal(catalog.getById('nope'), null);

console.log(`OsLogoCatalog tests passed (${ids.length} logos).`);
