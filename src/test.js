// Runs the final Lua script in fengari (Lua 5.3 in JS) with PROGAUD_TEST set,
// which executes the script's built-in self-test (all progressions x 12 roots
// x major/minor transposition + note range assertions) and skips the UI.
const fs = require('fs');
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require('fengari');

const L = lauxlib.luaL_newstate();
lualib.luaL_openlibs(L);

let printed = [];
lua.lua_pushcfunction(L, (L) => {
  const n = lua.lua_gettop(L);
  const parts = [];
  for (let i = 1; i <= n; i++) parts.push(to_jsstring(lua.lua_tostring(L, i)));
  printed.push(parts.join('\t'));
  return 0;
});
lua.lua_setglobal(L, to_luastring('print'));

lua.lua_newtable(L);
lua.lua_setglobal(L, to_luastring('reaper'));
lua.lua_newtable(L);
lua.lua_setglobal(L, to_luastring('gfx'));
lua.lua_pushboolean(L, true);
lua.lua_setglobal(L, to_luastring('PROGAUD_TEST'));

const src = fs.readFileSync(__dirname + '/../ProgressionAudition.lua', 'utf8');
const status = lauxlib.luaL_dostring(L, to_luastring(src));
if (status !== lua.LUA_OK) {
  console.error('LUA ERROR:', to_jsstring(lua.lua_tostring(L, -1)));
  process.exit(1);
}
console.log(printed.join('\n'));
console.log('fengari load + self-test: OK');
