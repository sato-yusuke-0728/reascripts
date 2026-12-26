// Smoke test for ComposerMemo.lua using fengari with stubbed reaper/gfx APIs.
// Simulates: open -> click "edit" (editor launch) -> click "add line" -> ESC close.
// Verifies the memo file is created with seed text and the added line is appended.
const fs = require('fs');
const path = require('path');
const os = require('os');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');

const RES = fs.mkdtempSync(path.join(os.tmpdir(), 'memo-test-'));
const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

const calls = { exec: [], quit: false, inputs: 0 };
let frameCount = 0;
let nextFrameRef = null;

function R(table, name, fn) { table[name] = fn; }
const reaper = {};
R(reaper, 'GetResourcePath', (L) => { lua.lua_pushstring(L, to_luastring(RES)); return 1; });
R(reaper, 'GetOS', (L) => { lua.lua_pushstring(L, to_luastring('Windows 10')); return 1; });
R(reaper, 'ExecProcess', (L) => { calls.exec.push(to_jsstring(lua.lua_tostring(L, 1))); lua.lua_pushboolean(L, true); return 1; });
R(reaper, 'GetUserInputs', (L) => { calls.inputs++; lua.lua_pushboolean(L, true); lua.lua_pushstring(L, to_luastring('テストの自戒')); return 2; });
R(reaper, 'defer', (L) => { lua.lua_pushvalue(L, 1); nextFrameRef = lauxlib.luaL_ref(L, lua.LUA_REGISTRYINDEX); return 0; });

const gfxState = { mouse_x: -1, mouse_y: -1, mouse_cap: 0, mouse_wheel: 0 };
const gfx = {};
R(gfx, 'init', () => 0);
R(gfx, 'set', () => 0);
R(gfx, 'rect', () => 0);
R(gfx, 'setfont', () => 0);
R(gfx, 'drawstr', () => 0);
R(gfx, 'measurestr', (L) => { const s = to_jsstring(lua.lua_tostring(L, 1)); lua.lua_pushnumber(L, [...s].length * 10); return 1; });
R(gfx, 'update', () => 0);
R(gfx, 'getchar', (L) => { lua.lua_pushnumber(L, frameCount >= 6 ? 27 : 0); return 1; });
R(gfx, 'quit', () => { calls.quit = true; return 0; });

function pushTable(name, obj, stateObj) {
  lua.lua_newtable(L);
  for (const [k, v] of Object.entries(obj)) { lua.lua_pushjsfunction(L, v); lua.lua_setfield(L, -2, to_luastring(k)); }
  if (stateObj) for (const [k, v] of Object.entries(stateObj)) { lua.lua_pushnumber(L, v); lua.lua_setfield(L, -2, to_luastring(k)); }
  lua.lua_setglobal(L, to_luastring(name));
}
pushTable('reaper', reaper);
pushTable('gfx', gfx, { ...gfxState, x: 0, y: 0 });

// fengari's io library has no file I/O: stub io.open over Node fs.
{
  lua.lua_newtable(L);
  lua.lua_pushjsfunction(L, (L) => {
    const p = to_jsstring(lua.lua_tostring(L, 1));
    const modeArg = lua.lua_tostring(L, 2);
    const mode = modeArg ? to_jsstring(modeArg) : 'r';
    if (mode.startsWith('w')) {
      try { fs.writeFileSync(p, ''); } catch { lua.lua_pushnil(L); return 1; }
    } else if (!fs.existsSync(p)) { lua.lua_pushnil(L); return 1; }
    lua.lua_newtable(L);
    lua.lua_pushjsfunction(L, (L) => { lua.lua_pushstring(L, to_luastring(fs.readFileSync(p, 'utf8'))); return 1; });
    lua.lua_setfield(L, -2, to_luastring('read'));
    lua.lua_pushjsfunction(L, (L) => { fs.appendFileSync(p, to_jsstring(lua.lua_tostring(L, 2))); lua.lua_pushboolean(L, true); return 1; });
    lua.lua_setfield(L, -2, to_luastring('write'));
    lua.lua_pushjsfunction(L, () => { lua.lua_pushboolean(L, true); return 1; });
    lua.lua_setfield(L, -2, to_luastring('close'));
    return 1;
  });
  lua.lua_setfield(L, -2, to_luastring('open'));
  lua.lua_setglobal(L, to_luastring('io'));
}

const src = fs.readFileSync(path.join(__dirname, '..', 'ComposerMemo.lua'), 'utf8');
const status = lauxlib.luaL_dostring(L, to_luastring(src));
if (status !== 0) { const v = lua.lua_tostring(L, -1); console.error('load error raw:', v ? Buffer.from(v).toString('hex').slice(0, 300) : '(non-string)'); process.exit(1); }

function setMouse(x, y, cap) {
  lauxlib.luaL_dostring(L, to_luastring(`gfx.mouse_x = ${x}; gfx.mouse_y = ${y}; gfx.mouse_cap = ${cap}; gfx.mouse_wheel = 0`));
}

let guard = 0;
while (nextFrameRef !== null && guard++ < 20) {
  frameCount++;
  const ref = nextFrameRef; nextFrameRef = null;
  if (frameCount === 2) setMouse(300, 25, 1);       // click 編集 (244..384, 12..42)
  else if (frameCount === 3) setMouse(300, 25, 0);  // release
  else if (frameCount === 4) setMouse(460, 25, 1);  // click 1行追加 (396..544, 12..42)
  else if (frameCount === 5) setMouse(460, 25, 0);  // release
  else setMouse(-1, -1, 0);
  lua.lua_rawgeti(L, lua.LUA_REGISTRYINDEX, ref);
  if (lua.lua_pcall(L, 0, 0, 0) !== 0) { const v = lua.lua_tostring(L, -1); console.error('frame error at frame', frameCount, 'raw:', v ? Buffer.from(v).toString('hex').slice(0,200) : '(non-string)'); process.exit(1); }
  lauxlib.luaL_unref(L, lua.LUA_REGISTRYINDEX, ref);
}

const memoFile = path.join(RES, 'ComposerMemo.txt');
const content = fs.existsSync(memoFile) ? fs.readFileSync(memoFile, 'utf8') : '';
console.log('frames run:', frameCount);
console.log('editor launches:', calls.exec.length, calls.exec[0] || '');
console.log('user inputs used:', calls.inputs);
console.log('gfx quit:', calls.quit);
console.log('memo has seed:', content.includes('自戒メモ'));
console.log('memo has added line:', content.includes('- テストの自戒'));
if (!calls.exec.length || !calls.quit || !content.includes('自戒メモ') || !content.includes('- テストの自戒')) {
  console.error('SMOKE TEST FAILED'); process.exit(1);
}
console.log('smoke test: OK');
