const fs=require('node:fs');
const {lua,lauxlib,lualib,to_luastring,to_jsstring}=require('fengari');
const state=lauxlib.luaL_newstate();
lualib.luaL_openlibs(state);
function run(source) {
  if(lauxlib.luaL_dostring(state,to_luastring(source))!==lua.LUA_OK)
    throw Error(to_jsstring(lua.lua_tostring(state,-1)));
}
const root='build/cabad_mixed_station/content/mixed_station/';
for(const name of ['layout','approaches'])
  run('package.preload["cabad_mixed_station::/mixed_station/'+name+'.lua"]=function() '+fs.readFileSync(root+name+'.lua','utf8')+' end');
run(fs.readFileSync('tests/fan-monotonicity.lua','utf8'));
