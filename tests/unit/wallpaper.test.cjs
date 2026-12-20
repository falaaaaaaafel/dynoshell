#!/usr/bin/env node
'use strict';

const assert = require('node:assert/strict');
const load = require('./_load.cjs');

const m = load('components/data/Wallpaper.js');
const plain = (value) => JSON.parse(JSON.stringify(value));
let cases = 0;
const check = (fn) => { fn(); cases++; };

// pictures
check(() => assert.equal(m.isImage('/a/b.JPG'), true));
check(() => assert.equal(m.isImage('/a/b.webp'), true));
check(() => assert.equal(m.isImage('/a/b.txt'), false));
check(() => assert.equal(m.isImage('/a/noext'), false));
check(() => assert.equal(m.isImage(null), false));

// paths
check(() => assert.equal(m.expandHome('~/Pictures/Wallpapers/', '/home/me'), '/home/me/Pictures/Wallpapers'));
check(() => assert.equal(m.expandHome('~', '/home/me'), '/home/me'));
check(() => assert.equal(m.expandHome('relative/x', '/home/me'), ''));
check(() => assert.equal(m.expandHome('/a\nb', '/home/me'), ''));
check(() => assert.equal(m.expandHome('/', '/home/me'), '/'));
check(() => assert.equal(m.fileUrl('/home/me/my #1?.png'), 'file:///home/me/my%20%231%3F.png'));
check(() => assert.equal(m.fileUrl('x.png'), ''));
check(() => assert.equal(m.fileName('/a/b/c.png'), 'c.png'));

// the folder listing
check(() => assert.deepEqual(plain(m.parseList('/w/b.png\n/w/A.jpg\n/w/notes.txt\nrelative.png\n/w/b.png\n\n/w/c.JPEG\n')), ['/w/A.jpg', '/w/b.png', '/w/c.JPEG']));
check(() => assert.deepEqual(plain(m.parseList('')), []));
check(() => {
    const c = m.listCommand('/home/me/Pictures');
    assert.deepEqual(plain(c.slice(0, 7)), ['find', '/home/me/Pictures/', '-maxdepth', '1', '-type', 'f', '(']);
    assert.equal(c[c.length - 1], ')');
    assert.ok(c.includes('*.webp'));
    assert.equal(c.filter(x => x === '-o').length, m.EXTENSIONS.length - 1);
});
check(() => assert.deepEqual(plain(m.listCommand('rel')), []));
check(() => assert.deepEqual(plain(m.listCommand('')), []));

// slideshow
check(() => assert.equal(m.nextPath(['/a', '/b', '/c'], '/b'), '/c'));
check(() => assert.equal(m.nextPath(['/a', '/b', '/c'], '/c'), '/a'));
check(() => assert.equal(m.nextPath(['/a', '/b'], '/zzz'), '/a'));
check(() => assert.equal(m.nextPath([], '/a'), ''));

// per screen
check(() => assert.deepEqual(plain(m.parsePerScreen('{"DP-1":"/w/a.png","bad name":"/w/b.png","HDMI-A-1":"rel.png","eDP-1":"/w/c.jpg"}')), { 'DP-1': '/w/a.png', 'eDP-1': '/w/c.jpg' }));
check(() => assert.deepEqual(plain(m.parsePerScreen('[1]')), {}));
check(() => assert.deepEqual(plain(m.parsePerScreen('nope')), {}));
check(() => assert.equal(m.withScreen({}, 'DP-1', '/w/a.png'), '{"DP-1":"/w/a.png"}'));
check(() => assert.equal(m.withScreen({ 'DP-1': '/w/a.png', 'eDP-1': '/w/c.png' }, 'DP-1', ''), '{"eDP-1":"/w/c.png"}'));
check(() => assert.equal(m.withScreen({ b: '/2', a: '/1' }, '-x', '/3'), '{"a":"/1","b":"/2"}'));
check(() => assert.equal(m.pathFor('DP-1', { 'DP-1': '/own.png' }, '/slide.png', '/common.png'), '/own.png'));
check(() => assert.equal(m.pathFor('eDP-1', { 'DP-1': '/own.png' }, '/slide.png', '/common.png'), '/slide.png'));
check(() => assert.equal(m.pathFor('eDP-1', {}, '', '/common.png'), '/common.png'));
check(() => assert.equal(m.pathFor('eDP-1', {}, '', ''), ''));

// fitting
check(() => assert.deepEqual(plain(m.fill('fill')), { fillMode: 'PreserveAspectCrop', screenSized: true }));
check(() => assert.deepEqual(plain(m.fill('fit')), { fillMode: 'PreserveAspectFit', screenSized: true }));
check(() => assert.deepEqual(plain(m.fill('stretch')), { fillMode: 'Stretch', screenSized: true }));
check(() => assert.deepEqual(plain(m.fill('center')), { fillMode: 'Pad', screenSized: false }));
check(() => assert.deepEqual(plain(m.fill('tile')), { fillMode: 'Tile', screenSized: false }));
check(() => assert.deepEqual(plain(m.fill('bogus')), { fillMode: 'PreserveAspectCrop', screenSized: true }));
check(() => assert.deepEqual(plain(m.FILL_OPTIONS.map(o => o.value)), plain(m.FILLS)));

// other wallpaper programs
check(() => assert.deepEqual(plain(m.RUNNING_COMMAND), ['pgrep', '-l', '-x', 'swww-daemon|awww-daemon|hyprpaper|swaybg|mpvpaper|wpaperd']));
check(() => assert.deepEqual(plain(m.parseRunning('1234 swww-daemon\n99 hyprpaper\n1235 swww-daemon\n7 bash\nweird\n')), ['swww-daemon', 'hyprpaper']));
check(() => assert.deepEqual(plain(m.parseRunning('')), []));
check(() => assert.deepEqual(plain(m.stopCommand('awww-daemon')), ['pkill', '-x', 'awww-daemon']));
check(() => assert.deepEqual(plain(m.stopCommand('Hyprland')), []));

console.log(`ok   wallpaper: ${cases} cases`);
