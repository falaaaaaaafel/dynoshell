#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const store = load('components/data/ConfigStore.js');
const { SCHEMA } = load('components/data/ConfigSchema.js');
const plain = (v) => JSON.parse(JSON.stringify(v));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// Schema sanity
check(() => assert.equal(new Set(SCHEMA.map((e) => e.k)).size, SCHEMA.length));      // unique keys
check(() => SCHEMA.forEach((e) => assert.ok(['bool', 'int', 'real', 'string'].includes(e.t), e.k)));
check(() => SCHEMA.forEach((e) => {                                                     // defaults satisfy their own rules
    const r = store.validate(SCHEMA, { [e.k]: e.d });
    assert.deepEqual(plain(r.problems), [], e.k);
    assert.deepEqual(plain(r.values), { [e.k]: e.d });
}));
check(() => assert.equal(Object.keys(store.defaults(SCHEMA)).length, SCHEMA.length));

// Migration
check(() => {
    const r = store.migrate({ a: 1 }, 1);
    assert.equal(r.from, 1); assert.equal(r.to, store.SCHEMA_VERSION); assert.equal(r.applied, store.SCHEMA_VERSION - 1);
});
check(() => assert.equal(store.migrate({}, store.SCHEMA_VERSION).applied, 0));
// 2 -> 3: the old default edge inset (4) is raised to the new default (8); a chosen value stays.
check(() => assert.equal(store.migrate({ hoverContentVerticalInset: 4 }, 2).values.hoverContentVerticalInset, 8));
check(() => assert.equal(store.migrate({ hoverContentVerticalInset: 9 }, 2).values.hoverContentVerticalInset, 9));
check(() => assert.equal(store.migrate({ hoverContentVerticalInset: 4 }, 3).values.hoverContentVerticalInset, 4));   // already current: untouched
check(() => assert.equal('hoverContentVerticalInset' in store.migrate({}, 2).values, false));                       // absent stays absent
check(() => assert.equal(store.migrate({}, 'junk').from, 1));
check(() => {
    const steps = { 1: (v) => ({ ...v, renamed: v.old, old: undefined }), 2: (v) => ({ ...v, two: true }) };
    const r = store.migrate({ old: 5 }, 1, steps, 3);
    assert.equal(r.to, 3); assert.equal(r.values.renamed, 5); assert.equal(r.values.two, true);
});
check(() => assert.equal(store.migrate({}, 1, {}, 5).to, 1));                            // missing step stops safely

// Validation
check(() => {
    const r = store.validate(SCHEMA, { topOffset: 500, motionSpeed: 'fast', appearanceMode: 'blue', dndScheduleStart: '25:99', shadowEnabled: 'yes', bogus: 1 });
    assert.equal(r.values.topOffset, 48);
    assert.equal(r.values.motionSpeed, 1.15);
    assert.equal(r.values.appearanceMode, 'dark');
    assert.equal(r.values.dndScheduleStart, '22:00');
    assert.equal(r.values.shadowEnabled, true);
    assert.ok(!('bogus' in r.values));
    assert.equal(r.problems.length, 6);
});
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15.7 }).values.topOffset, 16));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: NaN }).values.topOffset, 15));
check(() => assert.deepEqual(plain(store.validate(SCHEMA, { schemaVersion: 2 })), { values: {}, problems: [] }));
check(() => assert.equal(store.validate(SCHEMA, { weatherCountryCode: '' }).problems.length, 0));
check(() => assert.equal(store.validate(SCHEMA, { weatherCountryCode: 'IDN' }).problems.length, 1));
check(() => assert.equal(store.validate(SCHEMA, { shadowColor: '#12345' }).problems.length, 1));
check(() => assert.deepEqual(plain(store.changedValues({ a: 1, b: 2 }, { a: 1, b: 3, c: 4 })), { b: 3, c: 4 }));

// Export / import
check(() => {
    const text = store.exportText({ topOffset: 20, junk: 1 }, SCHEMA);
    const parsed = JSON.parse(text);
    assert.equal(parsed.format, 'dynoshell-settings'); assert.equal(parsed.schemaVersion, store.SCHEMA_VERSION);
    assert.deepEqual(parsed.values, { topOffset: 20 });
    const back = store.importText(text, SCHEMA);
    assert.equal(back.ok, true); assert.equal(back.values.topOffset, 20); assert.equal(back.problems.length, 0);
});
check(() => assert.equal(store.importText('nope', SCHEMA).ok, false));
check(() => assert.equal(store.importText('[1]', SCHEMA).ok, false));
check(() => assert.equal(store.importText('{"format":"other","values":{}}', SCHEMA).ok, false));
check(() => assert.match(store.importText(JSON.stringify({ format: 'dynoshell-settings', schemaVersion: 99, values: {} }), SCHEMA).error, /newer/));
check(() => {                                                                           // bare adapter file (version 1)
    const r = store.importText('{"schemaVersion":1,"topOffset":9,"accentThemeId":"amber"}', SCHEMA);
    assert.equal(r.ok, true); assert.equal(r.migratedFrom, 1); assert.equal(r.values.topOffset, 9);
});
check(() => assert.equal(store.importText('{"topOffset":9999}', SCHEMA).values.topOffset, 48));

// Profiles
check(() => {
    let text = '{}';
    const saved = store.saveProfile(text, ' Work ', { topOffset: 20, weatherLocationName: 'Oslo', osLogoId: 'arch', junk: 1 }, SCHEMA);
    assert.equal(saved.ok, true);
    const profiles = JSON.parse(saved.text);
    assert.deepEqual(Object.keys(profiles), ['Work']);
    assert.deepEqual(profiles.Work, { schemaVersion: store.SCHEMA_VERSION, values: { topOffset: 20 } });                                // personal values and junk excluded
    text = saved.text;
    assert.deepEqual(plain(store.profileNames(store.saveProfile(text, 'alpha', {}, SCHEMA).text)), ['alpha', 'Work']);
    assert.equal(store.profileForApply(text, 'Work', SCHEMA).values.topOffset, 20);
    assert.equal(store.profileForApply(text, 'Nope', SCHEMA).ok, false);
    assert.equal(store.parseProfiles(store.deleteProfile(text, 'Work')).Work, undefined);
});
check(() => assert.equal(store.saveProfile('{}', '', {}, SCHEMA).ok, false));
check(() => assert.equal(store.saveProfile('{}', 'x'.repeat(33), {}, SCHEMA).ok, false));
check(() => assert.deepEqual(plain(store.parseProfiles('garbage')), {}));
check(() => assert.deepEqual(plain(store.parseProfiles('[1]')), {}));
check(() => assert.deepEqual(plain(store.parseProfiles('{"ok":{},"bad":5}')), { ok: {} }));
check(() => assert.equal(store.profileForApply('{"p":{"topOffset":1}}', 'p', SCHEMA).values.topOffset, 8));   // clamped on apply

// Profiles: versioned, legacy flat format, hostile names
check(() => assert.equal(store.profileForApply('{"old":{"topOffset":9}}', 'old', SCHEMA).values.topOffset, 9));          // legacy flat profile
check(() => assert.equal(store.profileForApply('{"p":{"schemaVersion":99,"values":{}}}', 'p', SCHEMA).ok, false));       // saved by a newer build
check(() => assert.match(store.profileForApply('{"p":{"schemaVersion":99,"values":{}}}', 'p', SCHEMA).error, /newer/));
check(() => {                                                                                                          // old profile runs through migrations
    const seen = [];
    const migrations = { 1: (v) => { seen.push('1->2'); return v; } };
    store.profileForApply('{"old":{"topOffset":9}}', 'old', SCHEMA, migrations);
    assert.deepEqual(seen, ['1->2']);
});
for (const name of ['constructor', 'toString', '__proto__', 'hasOwnProperty']) {
    check(() => {
        assert.equal(store.profileForApply('{}', name, SCHEMA).ok, false, name);                       // not found, not an inherited function
        const saved = store.saveProfile('{}', name, { topOffset: 20 }, SCHEMA);
        assert.equal(saved.ok, true, name);
        assert.deepEqual(plain(store.profileNames(saved.text)), [name], name);
        assert.equal(store.profileForApply(saved.text, name, SCHEMA).values.topOffset, 20, name);
        assert.deepEqual(plain(store.profileNames(store.deleteProfile(saved.text, name))), [], name);
    });
}
check(() => assert.deepEqual(plain(store.profileNames('{"__proto__":{"a":1}}')), ['__proto__']));

// Clock separator: a settings file written before it existed stays valid and gets the default dot;
// a wrong value falls back to the dot instead of reaching a date format.
check(() => assert.equal(store.defaults(SCHEMA).clockSeparator, '.'));
check(() => assert.deepEqual(plain(store.validate(SCHEMA, { topOffset: 15, appearanceMode: 'dark' }).problems), []));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.clockSeparator, undefined));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: ':' }).values.clockSeparator, ':'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: '.' }).values.clockSeparator, '.'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: 'x' }).values.clockSeparator, '.'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: 5 }).values.clockSeparator, '.'));
check(() => assert.equal(store.validate(SCHEMA, { clockSeparator: "HH'" }).values.clockSeparator, '.'));
// It is part of a profile (it is an appearance choice).
// Keyboard, mouse and touchpad options (R26): an older file has none, a bad value is replaced,
// and they stay on this computer (never in a profile).
check(() => assert.equal(store.defaults(SCHEMA).inputOptionsJson, '{}'));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.inputOptionsJson, undefined));
check(() => assert.equal(store.validate(SCHEMA, { inputOptionsJson: '{"repeatRate":30}' }).values.inputOptionsJson, '{"repeatRate":30}'));
check(() => assert.equal(store.validate(SCHEMA, { inputOptionsJson: 5 }).values.inputOptionsJson, '{}'));
check(() => assert.equal(store.validate(SCHEMA, { inputOptionsJson: 'x'.repeat(5000) }).values.inputOptionsJson, '{}'));
check(() => assert.equal(store.profileValues({ inputOptionsJson: '{"repeatRate":30}', topOffset: 9 }, SCHEMA).inputOptionsJson, undefined));
check(() => assert.equal(store.profileValues({ clockSeparator: ':', topOffset: 9 }, SCHEMA).clockSeparator, ':'));

// Lock screen (R33): on by default; a file that stored a choice keeps it, a bad value gets the default.
check(() => assert.equal(store.defaults(SCHEMA).lockScreenEnabled, true));
check(() => assert.equal(store.validate(SCHEMA, { lockScreenEnabled: false }).values.lockScreenEnabled, false));
check(() => assert.equal(store.validate(SCHEMA, { topOffset: 15 }).values.lockScreenEnabled, undefined));   // absent: shell default
check(() => assert.equal(store.validate(SCHEMA, { lockScreenEnabled: 'yes' }).values.lockScreenEnabled, true));

console.log(`ConfigStore tests passed (${cases} cases).`);
