#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Recording.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

const path = '/home/me/Videos/ScreenRecordings/recording-20261223-101500.mkv';

check(() => assert.equal(m.savedPath(path + '\n'), path));
check(() => assert.equal(m.savedPath('noise\n  ' + path + '  \nmore\n'), path));
check(() => assert.equal(m.savedPath(''), ''));
check(() => assert.equal(m.savedPath(null), ''));
check(() => assert.equal(m.savedPath('/tmp/old.mp4\n'), ''));

check(() => assert.equal(m.fileName(path), 'recording-20261223-101500.mkv'));
check(() => assert.equal(m.fileName(''), ''));

check(() => {
    const cmd = plain(m.noticeCommand(path, false));
    assert.equal(cmd[0], 'notify-send');
    assert.equal(cmd[4], 'Recording saved');
    assert.equal(cmd[5], 'Saved as recording-20261223-101500.mkv.');
});
check(() => {
    const cmd = plain(m.noticeCommand(path, true));
    assert.equal(cmd[4], 'Recording stopped');
    assert.match(cmd[5], /was stopped\. Saved as recording-20261223-101500\.mkv/);
});
check(() => assert.match(plain(m.noticeCommand('', false))[5], /the recordings folder/));
check(() => {
    const cmd = plain(m.noticeCommand(path, true, true));
    assert.equal(cmd[4], 'Recording saved');
    assert.equal(cmd[5], 'Saved as recording-20261223-101500.mkv.');
});
check(() => assert.equal(plain(m.noticeCommand(path, false, true))[4], 'Recording saved'));

console.log(`ok   recording: ${cases} cases`);
