// Smoke test: loads the script with stubbed reaper/gfx APIs (no PROGAUD_TEST),
// drives a few UI frames, simulates Space (audition) and R (random audition)
// keypresses, and verifies MIDI notes were inserted and playback was triggered.
const fs = require('fs');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

const counts = { insertNote: 0, play: 0, createItem: 0 };
const deferQueue = [];
let getcharCalls = 0;
const getcharScript = [0, 32, 114, -1]; // no key, Space, R, close

function reg(name, fn) {
  lua.lua_pushcfunction(L, fn);
  lua.lua_setfield(L, -2, to_luastring(name));
}

// ---- reaper stub ----
lua.lua_newtable(L);
const R = (name, fn) => reg(name, fn);
R('GetExtState', (L) => { const key = to_jsstring(lua.lua_tostring(L, 2)); lua.lua_pushstring(L, to_luastring(key === 'voicingIdx' ? '6' : '')); return 1; });
R('SetExtState', () => 0);
R('GetOS', () => { lua.lua_pushstring(L, to_luastring('Windows 10')); return 1; });
R('GetSelectedTrack', () => { lua.lua_pushstring(L, to_luastring('track')); return 1; });
R('CountTracks', () => { lua.lua_pushinteger(L, 1); return 1; });
R('InsertTrackAtIndex', () => 0);
R('GetTrack', () => { lua.lua_pushstring(L, to_luastring('track')); return 1; });
R('GetSetMediaTrackInfo_String', () => { lua.lua_pushboolean(L, true); return 1; });
R('SetOnlyTrackSelected', () => 0);
R('GetCursorPosition', () => { lua.lua_pushnumber(L, 0); return 1; });
R('TimeMap2_timeToBeats', () => { for (const v of [0, 0, 4, 0, 4]) lua.lua_pushnumber(L, v); return 5; });
R('TimeMap2_beatsToTime', (L) => { const b = lua.lua_tonumber(L, 2); lua.lua_pushnumber(L, b * 0.5); return 1; });
R('CreateNewMIDIItemInProj', () => { counts.createItem++; lua.lua_pushstring(L, to_luastring('item')); return 1; });
R('GetActiveTake', () => { lua.lua_pushstring(L, to_luastring('take')); return 1; });
R('GetSetMediaItemTakeInfo_String', () => { lua.lua_pushboolean(L, true); return 1; });
R('MIDI_GetPPQPosFromProjTime', (L) => { const t = lua.lua_tonumber(L, 3); lua.lua_pushnumber(L, t * 960); return 1; });
R('MIDI_InsertNote', () => { counts.insertNote++; lua.lua_pushboolean(L, true); return 1; });
R('MIDI_Sort', () => 0);
R('SetMediaItemInfo_Value', () => { lua.lua_pushboolean(L, true); return 1; });
R('UpdateItemInProject', () => { lua.lua_pushboolean(L, true); return 1; });
R('ValidatePtr2', () => { lua.lua_pushboolean(L, false); return 1; });
R('GetMediaItem_Track', () => { lua.lua_pushstring(L, to_luastring('track')); return 1; });
R('DeleteTrackMediaItem', () => { lua.lua_pushboolean(L, true); return 1; });
R('GetSet_LoopTimeRange', () => 0);
R('GetSetRepeat', () => { lua.lua_pushinteger(L, 0); return 1; });
R('GetPlayState', () => { lua.lua_pushinteger(L, 0); return 1; });
R('OnStopButton', () => 0);
R('OnPlayButton', () => { counts.play++; return 0; });
R('SetEditCurPos', () => 0);
R('Undo_BeginBlock', () => 0);
R('Undo_EndBlock', () => 0);
R('defer', (L) => { deferQueue.push(lua.lua_topointer ? 0 : 0); lua.lua_pushvalue(L, 1); lua.luaL_ref(L, lua.LUA_REGISTRYINDEX); deferQueue[deferQueue.length - 1] = lua.luaL_ref ? deferQueue[deferQueue.length - 1] : 0; return 0; });
lua.lua_setglobal(L, to_luastring('reaper'));

// The defer stub above is awkward; replace with a registry-ref based queue.
deferQueue.length = 0;
lua.lua_getglobal(L, to_luastring('reaper'));
lua.lua_pushcfunction(L, (L) => {
  lua.lua_pushvalue(L, 1);
  const ref = lauxlib.luaL_ref(L, lua.LUA_REGISTRYINDEX);
  deferQueue.push(ref);
  return 0;
});
lua.lua_setfield(L, -2, to_luastring('defer'));
lua.lua_pop(L, 1);

// ---- gfx stub ----
lua.lua_newtable(L);
const G = (name, fn) => reg(name, fn);
G('init', () => 0);
G('setfont', () => 0);
G('set', () => 0);
G('rect', () => 0);
G('drawstr', () => 0);
G('measurestr', (L) => { const s = to_jsstring(lua.lua_tostring(L, 1)); lua.lua_pushnumber(L, [...s].length * 8); lua.lua_pushnumber(L, 16); return 2; });
G('getchar', () => { const v = getcharScript[Math.min(getcharCalls, getcharScript.length - 1)]; getcharCalls++; lua.lua_pushinteger(L, v); return 1; });
lua.lua_pushnumber(L, 0); lua.lua_setfield(L, -2, to_luastring('mouse_x'));
lua.lua_pushnumber(L, 0); lua.lua_setfield(L, -2, to_luastring('mouse_y'));
lua.lua_pushnumber(L, 0); lua.lua_setfield(L, -2, to_luastring('mouse_cap'));
lua.lua_pushnumber(L, 0); lua.lua_setfield(L, -2, to_luastring('x'));
lua.lua_pushnumber(L, 0); lua.lua_setfield(L, -2, to_luastring('y'));
lua.lua_setglobal(L, to_luastring('gfx'));

// ---- load and drive frames ----
const src = fs.readFileSync(__dirname + '/../ProgressionAudition.lua', 'utf8');
let status = lauxlib.luaL_dostring(L, to_luastring(src));
if (status !== lua.LUA_OK) { console.error('LOAD ERROR:', to_jsstring(lua.lua_tostring(L, -1))); process.exit(1); }

let frames = 0;
while (deferQueue.length && frames < 10) {
  const ref = deferQueue.shift();
  lua.lua_rawgeti(L, lua.LUA_REGISTRYINDEX, ref);
  status = lua.lua_pcall(L, 0, 0, 0);
  if (status !== lua.LUA_OK) { console.error('FRAME ERROR:', to_jsstring(lua.lua_tostring(L, -1))); process.exit(1); }
  frames++;
}
console.log(`frames run: ${frames}`);
console.log(`items created: ${counts.createItem}, notes inserted: ${counts.insertNote}, play pressed: ${counts.play}`);
if (counts.createItem < 2 || counts.insertNote < 20 || counts.play < 2) {
  console.error('SMOKE TEST FAILED: audition path did not run as expected');
  process.exit(1);
}
console.log('smoke test: OK');
