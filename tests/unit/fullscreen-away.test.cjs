#!/usr/bin/env node
'use strict';

// An app opened over a full-screen app goes to the nearest empty workspace
// (FullscreenAway.js). Real Lua runs the hook on a small stand-in for
// Hyprland, in the order in which Hyprland opens a window.

const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const load = require('./_load.cjs');

const away = load('components/data/FullscreenAway.js');

let count = 0;
const check = fn => { fn(); count++; };
const which = name => { try { return execFileSync('sh', ['-c', `command -v ${name}`]).toString().trim(); } catch (e) { return ''; } };

check(() => assert.ok(away.lua(true).startsWith(away.lua(false).replace('DYNOSHELL_AWAY = nil', ''))));
check(() => assert.ok(!away.lua(false).includes('hl.on')));

const DESKTOP = `
local spaces, windows, hooks, timers, focus = {}, {}, {}, {}, "A"
local bound = {}
shown = { A = nil, B = nil }
local function space(id, monitor)
  if not spaces[id] then
    local ws = { id = id, name = tostring(id), special = false, monitor = { name = bound[id] or monitor or focus } }
    spaces[id] = setmetatable(ws, { __index = function(_, k)
      local n, film = 0, nil
      for _, w in pairs(windows) do if w.workspace == ws then n = n + 1 if (w.fullscreen or 0) > 0 then film = w end end end
      if k == "windows" then return n end
      if k == "fullscreen_window" then return film end
      if k == "fullscreen_mode" then return film and film.fullscreen or 0 end
      if k == "active" then return shown[ws.monitor.name] == ws end
    end })
  end
  return spaces[id]
end
local function fire(event, w) for _, h in ipairs({ table.unpack(hooks) }) do if h.event == event then h.run(w) end end end
local function at(sel) return windows[sel:gsub("^address:", "")] end
hl = {
  on = function(event, run) local h = { event = event, run = run }
    function h:remove() for i, o in ipairs(hooks) do if o == h then table.remove(hooks, i) end end end
    hooks[#hooks + 1] = h return h end,
  get_workspaces = function() local all = {} for _, ws in pairs(spaces) do all[#all + 1] = ws end return all end,
  get_windows = function() local all = {} for _, w in pairs(windows) do all[#all + 1] = w end return all end,
  get_window = function(sel) return at(sel) end,
  get_active_window = function() return nil end,
  get_active_monitor = function() return { name = focus } end,
  get_active_workspace = function(monitor) return shown[monitor or focus] end,
  timer = function(run) timers[#timers + 1] = run end,
  dispatch = function(run) run() end,
  dsp = {
    focus = function(t) return function()
      if t.workspace then local ws = space(tonumber(t.workspace)) shown[ws.monitor.name] = ws focus = ws.monitor.name end
      if t.monitor then focus = t.monitor end
    end end,
    window = {
      move = function(t) return function() at(t.window).workspace = space(tonumber(t.workspace)) end end,
      alter_zorder = function(t) return function() at(t.window).hidden = t.mode ~= "top" end end
    },
    workspace = { move = function(t) return function() space(tonumber(t.workspace)).monitor = { name = t.monitor } end end }
  }
}
function bind(id, monitor) bound[id] = monitor end
function look(id, monitor) hl.dispatch(hl.dsp.focus({ workspace = tostring(id) })) end
function old(name, id, monitor, mode) windows[name] = { address = name, class = name, pid = 1, floating = false, workspace = space(id, monitor), fullscreen = mode } end
function open(name, more)
  local w = { address = name, class = name, pid = 2, floating = false, workspace = shown[focus] }
  for k, v in pairs(more or {}) do w[k] = v end
  windows[name] = w
  local first = w.workspace
  fire("window.open_early", w)
  -- Hyprland still goes by the workspace the window had at first.
  if w.workspace ~= first and first.fullscreen_mode > 0 and not w.floating then w.hidden = true end
  fire("window.open", w)
end
function close(name) local w = windows[name] fire("window.close", w) windows[name] = nil
  for _, run in ipairs(timers) do run() end timers = {} end
function where(name) return windows[name].workspace.name .. (windows[name].hidden and " hidden" or "") end
function say() print(#hooks, focus, shown.A and shown.A.name, shown.B and shown.B.name, DYNOSHELL_AWAY and DYNOSHELL_AWAY.why) end
`;

if (which('lua')) {
    const run = (steps, times = 1) => execFileSync('lua', ['-'], { input: `${DESKTOP}\n${`do ${away.lua(true)} end\n`.repeat(times)}\n${steps}` }).toString().trim().replace(/\t/g, ' ');
    const film = 'old("film", 3, "A", 2) shown.A = film look(3) ';

    // The nearest empty one, the next number first; the screen goes with it.
    check(() => assert.equal(run(film + 'open("app") print(where("app")) say()'), '4\n3 A 4 nil nil'));
    check(() => assert.equal(run(film + 'old("x", 4, "A") open("app") print(where("app"))'), '2'));
    check(() => assert.equal(run(film + 'old("x", 4, "A") old("y", 5, "A") old("z", 2, "B") old("q", 1, "A") open("app") print(where("app"))'), '6'));
    // Ten before eleven, and never one of another monitor.
    check(() => assert.equal(run('old("film", 10, "A", 2) look(10) old("x", 9, "A") open("app") print(where("app"))'), '8'));
    check(() => assert.equal(run('bind(4, "B") bind(2, "B") ' + film + 'open("app") print(where("app")) say()'), '5\n3 A 5 nil nil'));

    // The next app joins the first; the last one to close goes back.
    check(() => assert.equal(run(film + 'open("a") open("b") print(where("b")) close("a") say() close("b") say()'), '4\n3 A 4 nil nil\n3 A 3 nil nil'));
    // Not when the person has gone on, or full screen has ended.
    check(() => assert.equal(run(film + 'open("a") look(7) close("a") say()'), '3 A 7 nil nil'));
    check(() => assert.equal(run(film + 'open("a") hl.get_window("film").fullscreen = 0 close("a") say()'), '3 A 4 nil nil'));

    // Maximised, a dialog, a pinned window and a hidden terminal's app stay.
    check(() => assert.equal(run('old("film", 3, "A", 1) look(3) open("a") print(where("a"))'), '3'));
    for (const more of ['floating = true', 'floating = true, pid = 1', 'pinned = true', 'swallowing = {}'])
        check(() => assert.equal(run(`${film}open("a", { ${more} }) print(where("a"))`), '3', more));

    // Another monitor keeps the focus.
    check(() => assert.equal(run('old("film", 3, "A", 2) look(3) old("x", 5, "B") look(5) open("a", { workspace = hl.get_window("film").workspace }) print(where("a")) say()'), '4\n3 B 4 5 nil'));
    // A workspace that is not shown: the app goes, the screen stays.
    check(() => assert.equal(run(film + 'look(7) open("a", { workspace = hl.get_window("film").workspace }) print(where("a")) say()'), '4\n3 A 7 nil nil'));

    // Sent again it is there once; turned off it is gone.
    check(() => assert.equal(run(film + 'open("a") print(where("a")) say()', 3), '4\n3 A 4 nil nil'));
    check(() => assert.equal(run(`do ${away.lua(false)} end ${film} open("a") print(where("a")) say()`), '3\n0 A 3 nil nil'));
}

console.log(`ok   fullscreen-away: ${count} cases`);
