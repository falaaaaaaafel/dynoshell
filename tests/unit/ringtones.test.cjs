#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const load = require('./_load.cjs');

const m = load('components/data/Ringtones.js');
let count = 0;
const ok = (cond, msg) => { assert.ok(cond, msg); count += 1; };
const plain = (v) => JSON.parse(JSON.stringify(v));
const eq = (a, b, msg) => { assert.deepEqual(plain(a), plain(b), msg); count += 1; };

// The packed sounds match the catalogue: every pack has every sound, small.
const root = path.join(__dirname, '../..');
const index = JSON.parse(fs.readFileSync(path.join(root, 'assets/sounds/index.json'), 'utf8'));
eq(index.packs.map((p) => p.id), m.packIds(), 'index.json packs');
for (const p of index.packs) {
    eq(p.sounds.map((s) => s.id).sort(), m.soundIds().slice().sort(), `${p.id}: sounds`);
    for (const s of m.soundIds()) {
        const file = path.join(root, 'assets/sounds', p.id, s + '.ogg');
        const size = fs.statSync(file).size;
        ok(size > 500 && size < 40000, `${p.id}/${s}.ogg is ${size} bytes`);
        ok(fs.readFileSync(file).subarray(0, 4).toString() === 'OggS', `${p.id}/${s}.ogg is Ogg`);
    }
}
// speaker-test.wav is the Sound page's speaker test (AudioDevices.js).
const extra = fs.readdirSync(path.join(root, 'assets/sounds'))
    .filter((f) => !['index.json', 'speaker-test.wav'].includes(f) && !m.packIds().includes(f));
eq(extra, [], 'no stray files in assets/sounds');
// Every event's default sound exists.
for (const e of m.EVENTS) ok(m.sound(e.sound), `${e.id}: sound ${e.sound}`);
for (const e of m.EVENTS) ok(m.GROUPS.some((g) => g.id === e.group), `${e.id}: group`);

// Tones.
eq(m.cleanTone(''), '');
eq(m.cleanTone('none'), 'none');
eq(m.cleanTone('pack:bells/reminder'), 'pack:bells/reminder');
eq(m.cleanTone('pack:bells/nope'), '');
eq(m.cleanTone('pack:nope/reminder'), '');
eq(m.cleanTone('file:/home/a/song.ogg'), 'file:/home/a/song.ogg');
eq(m.cleanTone('file:song.ogg'), '', 'relative path refused');
eq(m.cleanTone('file:/home/a/song.txt'), '', 'not audio refused');
eq(m.cleanTone('file:/a\n.ogg'), '');
eq(m.cleanTone(null), '');
eq(m.fileTone(' /x/y.MP3 '), 'file:/x/y.MP3');
eq(m.fileProblem('x.ogg'), 'Give the full path, starting with /.');
eq(m.fileProblem('/x.doc'), 'Use an OGG, Opus, WAV, FLAC or MP3 file.');
eq(m.fileProblem('/x.flac'), '');
eq(m.tonePath('', 'wood', 'reminder', '/s/'), '/s/wood/reminder.ogg');
eq(m.tonePath('', 'nope', 'wrong-password', '/s'), '/s/glass/error.ogg', 'unknown pack falls back to glass');
eq(m.tonePath('pack:aurora/alarm', 'wood', 'reminder', '/s'), '/s/aurora/alarm.ogg');
eq(m.tonePath('file:/m/a.wav', 'wood', 'reminder', '/s'), '/m/a.wav');
eq(m.tonePath('none', 'wood', 'reminder', '/s'), '');
eq(m.toneLabel('pack:bells/reminder'), 'Bells · Reminder');
eq(m.toneLabel('file:/m/My song.ogg'), 'My song.ogg');
eq(m.toneLabel('none'), 'Silent');
eq(m.toneLabel('', 'glass', 'wrong-password'), 'Pack sound (Oops)');

// Per event: defaults, changes, only differences saved.
const ev = m.events('');
eq(ev.notification, { on: true, tone: '' });
eq(ev.volume, { on: false, tone: '' }, 'volume ticks off by default');
eq(Object.keys(ev).length, m.EVENTS.length);
let text = m.setEvent('{}', 'volume', { on: true });
eq(JSON.parse(text), { volume: { on: true } });
text = m.setEvent(text, 'alarm', { tone: 'pack:kalimba/alarm' });
eq(m.events(text).alarm, { on: true, tone: 'pack:kalimba/alarm' });
text = m.setEvent(text, 'volume', { on: false });
eq(JSON.parse(text), { alarm: { tone: 'pack:kalimba/alarm' } }, 'back to default is dropped');
eq(m.setEvent('{}', 'nope', { on: false }), '{}');
eq(m.events('{"lock":{"on":"yes","tone":"pack:x/y"}}').lock, { on: true, tone: '' }, 'bad values ignored');
eq(m.events('not json').unlock, { on: true, tone: '' });

// Per app.
let apps = m.setAppTone('{}', ' Telegram ', 'pack:bubbles/message');
apps = m.setAppTone(apps, 'mail', 'pack:bells/notification');
eq(m.appTones(apps).map((a) => a.app), ['mail', 'Telegram'], 'sorted, trimmed');
eq(m.appTone(apps, 'telegram'), 'pack:bubbles/message', 'case does not matter');
apps = m.setAppTone(apps, 'Telegram', '');
eq(m.appTones(apps).length, 1, 'empty tone removes');
eq(m.appTones('{"x":"bad"}'), []);

// Quiet hours.
eq(m.minutes('07:05'), 425);
eq(m.minutes('24:00'), -1);
ok(m.inQuietHours(23 * 60, '22:00', '07:00'));
ok(m.inQuietHours(6 * 60 + 59, '22:00', '07:00'));
ok(!m.inQuietHours(7 * 60, '22:00', '07:00'), 'the end is not quiet');
ok(m.inQuietHours(13 * 60, '12:00', '14:00'));
ok(!m.inQuietHours(11 * 60, '12:00', '14:00'));
ok(!m.inQuietHours(600, '10:00', '10:00'), 'equal ends: never');
ok(!m.inQuietHours(600, 'x', '10:00'));

// decide().
const prefs = { soundsEnabled: true, soundPack: 'wood', soundVolume: 80, soundEventsJson: '{}', soundAppTonesJson: '{}',
    soundUiClicks: false, soundQuietHours: true, soundQuietFrom: '22:00', soundQuietTo: '07:00', soundQuietFullscreen: true, soundDndMutes: true };
const ctx = (extra) => Object.assign({ prefs, soundsDir: '/s', nowMinutes: 12 * 60, dnd: false, fullscreen: false }, extra);
eq(m.decide('notification', ctx()), { play: true, path: '/s/wood/notification.ogg', volume: 0.8, reason: '' });
eq(m.decide('notification', ctx({ dnd: true })).reason, 'Do Not Disturb');
eq(m.decide('alarm', ctx({ dnd: true })).play, true, 'alarms ring through Do Not Disturb');
eq(m.decide('lock', ctx({ nowMinutes: 23 * 60 })).reason, 'quiet hours');
eq(m.decide('timer', ctx({ nowMinutes: 23 * 60, fullscreen: true })).play, true, 'timers ring through quiet hours');
eq(m.decide('screenshot', ctx({ fullscreen: true })).reason, 'an app is full screen');
eq(m.decide('screenshot', ctx({ fullscreen: true, prefs: Object.assign({}, prefs, { soundQuietFullscreen: false }) })).play, true);
eq(m.decide('ui-click', ctx()).reason, 'interface taps are off');
const clicks = m.decide('ui-click', ctx({ prefs: Object.assign({}, prefs, { soundUiClicks: true }) }));
eq([clicks.play, clicks.path, clicks.volume], [true, '/s/wood/click.ogg', 0.4], 'taps are half as loud');
eq(m.decide('volume', ctx()).reason, 'this event is off');
eq(m.decide('notification', ctx({ prefs: Object.assign({}, prefs, { soundsEnabled: false }) })).reason, 'sounds are off');
eq(m.decide('notification', ctx({ app: 'TELEGRAM', prefs: Object.assign({}, prefs, { soundAppTonesJson: '{"Telegram":"pack:bubbles/message"}' }) })).path,
    '/s/bubbles/message.ogg', 'per app tone');
eq(m.decide('notification', ctx({ prefs: Object.assign({}, prefs, { soundEventsJson: '{"notification":{"tone":"none"}}' }) })).reason, 'silent');
eq(m.decide('notification', ctx({ prefs: Object.assign({}, prefs, { soundVolume: 0 }) })).reason, 'volume is 0');
eq(m.decide('nope', ctx()).reason, 'unknown event');
eq(m.volume('x'), 0.7);
eq(m.volume(250), 1);

// USB devices.
eq(m.usbEvent('UDEV  [8214.552904] add      /devices/pci0000:00/0000:00:14.0/usb1/1-2 (usb)'), 'device-added');
eq(m.usbEvent('UDEV  [8220.1] remove   /devices/pci0000:00/0000:00:14.0/usb1/1-2 (usb)'), 'device-removed');
eq(m.usbEvent('UDEV  [8220.1] bind     /devices/pci0000:00/0000:00:14.0/usb1/1-2 (usb)'), '', 'bind is not a plug');
eq(m.usbEvent('KERNEL[8220.1] add      /devices/x (usb)'), '', 'kernel lines are ignored (udev follows)');
eq(m.usbEvent('monitor will print the received events for:'), '');
eq(m.USB_EVENTS_COMMAND[0], 'udevadm');

// Rising alarm volume.
eq(m.riseVolume(0, 30, 1), 0.2);
eq(m.riseVolume(30000, 30, 1), 1);
ok(m.riseVolume(15000, 30, 1) > 0.5 && m.riseVolume(15000, 30, 1) < 0.7, 'smooth middle');
eq(m.riseVolume(5000, 0, 0.6), 0.6, 'no rise: full volume');

console.log(`Ringtones tests passed (${count} cases).`);
