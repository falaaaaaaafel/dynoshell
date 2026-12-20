#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/AudioDevices.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const vol = (l, r) => ({ 'front-left': { value: 0, value_percent: l + '%', db: '' }, 'front-right': { value: 0, value_percent: r + '%', db: '' } });

// info
check(() => assert.deepEqual(plain(m.parseInfo('{"server_name":"PulseAudio (on PipeWire 1.2.0)","default_sink_name":"alsa_output.pci","default_source_name":"alsa_input.pci"}')),
    { defaultSink: 'alsa_output.pci', defaultSource: 'alsa_input.pci' }));
check(() => assert.deepEqual(plain(m.parseInfo('not json')), { defaultSink: '', defaultSource: '' }));
check(() => assert.deepEqual(plain(m.parseInfo('[1,2]')), { defaultSink: '', defaultSource: '' }));
check(() => assert.deepEqual(plain(m.parseInfo('{"default_sink_name":null}')), { defaultSink: '', defaultSource: '' }));

// volume: the loudest channel; unknown is -1
check(() => assert.equal(m.volumePercent(vol(40, 55)), 55));
check(() => assert.equal(m.volumePercent({ mono: { value_percent: '120%' } }), 120));
check(() => assert.equal(m.volumePercent({ mono: { error: '(invalid)' } }), -1));
check(() => assert.equal(m.volumePercent(null), -1));

// sinks: the default first, then by name; label from description
const sinks = JSON.stringify([
    { index: 51, name: 'alsa_output.pci.hdmi', description: 'HDMI / DisplayPort', mute: false, volume: vol(100, 100), properties: { 'device.icon_name': 'video-display' }, monitor_source: 'alsa_output.pci.hdmi.monitor' },
    { index: 52, name: 'bluez_output.AA_BB', description: 'Sony WH-1000XM4', mute: true, volume: vol(30, 30), properties: { 'device.form_factor': 'headphone' } },
    { index: 50, name: 'alsa_output.pci.analog', description: 'Built-in Audio', mute: false, volume: vol(45, 50), properties: {} },
]);
check(() => {
    const d = plain(m.parseDevices(sinks, 'bluez_output.AA_BB', 'sink'));
    assert.deepEqual(d.map(x => x.name), ['bluez_output.AA_BB', 'alsa_output.pci.analog', 'alsa_output.pci.hdmi']);
    assert.deepEqual(d[0], { index: 52, name: 'bluez_output.AA_BB', label: 'Sony WH-1000XM4', volume: 30, muted: true, isDefault: true, icon: 'headphones' });
    assert.equal(d[1].volume, 50);
    assert.equal(d[1].icon, 'sound');
    // A sink's own monitor_source does not hide it.
    assert.equal(d.length, 3);
});
// no description: the device description property, then the name
check(() => {
    const d = plain(m.parseDevices(JSON.stringify([{ index: 1, name: 'x_out', properties: { 'device.description': 'Desk speakers' } }, { index: 2, name: 'y_out' }]), '', 'sink'));
    assert.deepEqual(d.map(x => x.label), ['Desk speakers', 'y_out']);
    assert.ok(d.every(x => x.isDefault === false));
});

// sources: monitors are not microphones
const sources = JSON.stringify([
    { index: 60, name: 'alsa_output.pci.analog.monitor', description: 'Monitor of Built-in Audio', mute: false, volume: vol(100, 100), monitor_source: 'alsa_output.pci.analog', properties: { 'device.class': 'monitor' } },
    { index: 61, name: 'alsa_input.pci.analog', description: 'Built-in Microphone', mute: false, volume: vol(70, 70), monitor_source: '', properties: {} },
    { index: 62, name: 'bluez_input.AA_BB', description: 'Headset microphone', mute: true, volume: vol(80, 80), properties: { 'device.form_factor': 'headset' } },
    { index: 63, name: 'easyeffects_source', description: 'Easy Effects', properties: { 'device.class': 'monitor' } },
    { index: 64, name: 'weird.monitor', description: 'Weird' },
    { index: 65, name: 'mic_na', description: 'Mic n/a', monitor_source: 'n/a' },
]);
check(() => {
    const d = plain(m.parseDevices(sources, 'alsa_input.pci.analog', 'source'));
    assert.deepEqual(d.map(x => x.name), ['alsa_input.pci.analog', 'bluez_input.AA_BB', 'mic_na']);
    assert.equal(d[0].icon, 'mic');
    assert.equal(d[1].icon, 'headphones');
    assert.equal(d[1].muted, true);
});
check(() => assert.deepEqual(plain(m.parseDevices('', '', 'sink')), []));
check(() => assert.deepEqual(plain(m.parseDevices('{"a":1}', '', 'sink')), []));
check(() => assert.deepEqual(plain(m.parseDevices('[null, 3, {"index": 1}]', '', 'sink')), []));

// chosen: the default, else the first
check(() => assert.equal(m.chosen(m.parseDevices(sinks, 'alsa_output.pci.analog', 'sink')).name, 'alsa_output.pci.analog'));
check(() => assert.equal(m.chosen(m.parseDevices(sinks, 'gone', 'sink')).name, 'alsa_output.pci.analog'));
check(() => assert.equal(m.chosen([]), null));

// streams: apps, sorted; event sounds left out
const streams = JSON.stringify([
    { index: 90, sink: 50, corked: false, mute: false, volume: vol(80, 80), properties: { 'application.name': 'Spotify', 'media.name': 'Song title', 'application.icon_name': 'spotify' } },
    { index: 88, sink: 50, corked: true, mute: true, volume: vol(100, 100), properties: { 'application.name': 'Firefox', 'media.name': 'Firefox' } },
    { index: 91, sink: 50, properties: { 'application.name': 'GNOME Shell', 'media.role': 'event' } },
    { index: 92, sink: 50, volume: vol(20, 20), properties: { 'application.process.binary': 'mpv' } },
    { index: 93, sink: 50, properties: {} },
    { sink: 50, properties: { 'application.name': 'No index' } },
]);
check(() => {
    const s = plain(m.parseStreams(streams));
    assert.deepEqual(s.map(x => x.label), ['Firefox', 'mpv', 'Spotify', 'Unknown app']);
    assert.deepEqual(s[0], { index: 88, label: 'Firefox', detail: '', volume: 100, muted: true, paused: true, iconName: '' });
    assert.deepEqual(s[2], { index: 90, label: 'Spotify', detail: 'Song title', volume: 80, muted: false, paused: false, iconName: 'spotify' });
    assert.equal(s[3].volume, -1);
});
check(() => assert.deepEqual(plain(m.parseStreams('oops')), []));

// events
check(() => assert.equal(m.isDeviceEvent("Event 'change' on sink #50"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'new' on sink-input #93"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'remove' on source #62"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'change' on server #4294967295"), true));
check(() => assert.equal(m.isDeviceEvent("Event 'change' on client #12"), false));
check(() => assert.equal(m.isDeviceEvent("Event 'new' on source-output #7"), false));
check(() => assert.equal(m.isDeviceEvent('garbage'), false));

// commands
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', 'bluez_output.AA_BB.1')), ['pactl', 'set-default-sink', 'bluez_output.AA_BB.1']));
check(() => assert.deepEqual(plain(m.setDefaultCommand('source', 'alsa_input.pci-0000_00_1f.3.analog-stereo')), ['pactl', 'set-default-source', 'alsa_input.pci-0000_00_1f.3.analog-stereo']));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', '-h')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', 'a b')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', 'x;rm')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('card', 'x')), []));
check(() => assert.deepEqual(plain(m.setDefaultCommand('sink', '')), []));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('source', 'mic_a', 64.6)), ['pactl', 'set-source-volume', 'mic_a', '65%']));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('sink', 'out', 400)), ['pactl', 'set-sink-volume', 'out', '150%']));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('sink', 'out', -5)), ['pactl', 'set-sink-volume', 'out', '0%']));
check(() => assert.deepEqual(plain(m.setDeviceVolumeCommand('sink', 'out', 'x')), []));
check(() => assert.deepEqual(plain(m.setDeviceMuteCommand('source', 'mic_a', true)), ['pactl', 'set-source-mute', 'mic_a', '1']));
check(() => assert.deepEqual(plain(m.setDeviceMuteCommand('source', 'mic_a', false)), ['pactl', 'set-source-mute', 'mic_a', '0']));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand(90, 30)), ['pactl', 'set-sink-input-volume', '90', '30%']));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand(-1, 30)), []));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand(1.5, 30)), []));
check(() => assert.deepEqual(plain(m.setStreamVolumeCommand('9; x', 30)), []));
check(() => assert.deepEqual(plain(m.setStreamMuteCommand(88, false)), ['pactl', 'set-sink-input-mute', '88', '0']));
check(() => assert.deepEqual(plain(m.setStreamMuteCommand(undefined, true)), []));

console.log(`ok   audio-devices: ${cases} cases`);
