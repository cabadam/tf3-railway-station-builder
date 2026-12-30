const fs = require('node:fs');
const {lua,lauxlib,lualib,to_luastring,to_jsstring} = require('fengari');
const L=lauxlib.luaL_newstate(); lualib.luaL_openlibs(L);
const root='build/cabad_mixed_station/content/mixed_station/';
for(const name of fs.readdirSync(root).filter(n=>n.endsWith('.lua'))){
  const status=lauxlib.luaL_loadbuffer(L,to_luastring(fs.readFileSync(root+name,'utf8')),null,to_luastring(name));
  if(status!==lua.LUA_OK) throw Error(to_jsstring(lua.lua_tostring(L,-1)));
  lua.lua_pop(L,1); console.log('Compiled '+name);
}
function run(source){const s=lauxlib.luaL_dostring(L,to_luastring(source)); if(s!==lua.LUA_OK)throw Error(to_jsstring(lua.lua_tostring(L,-1)));}
run('package.preload["cabad_mixed_station::/mixed_station/layout.lua"]=function() '+fs.readFileSync(root+'layout.lua','utf8')+' end');
run('package.preload["cabad_mixed_station::/mixed_station/approaches.lua"]=function() '+fs.readFileSync(root+'approaches.lua','utf8')+' end');
run(fs.readFileSync('tests/test-fan-size.lua','utf8'));
run('package.preload["cabad_mixed_station::/mixed_station/terrain_approaches.lua"]=function() '+fs.readFileSync(root+'terrain_approaches.lua','utf8')+' end');
run(fs.readFileSync('tests/test-layout.lua','utf8'));

run('package.preload["cabad_mixed_station::/mixed_station/resources.lua"]=function() '+fs.readFileSync(root+'resources.lua','utf8')+' end');
run('package.preload["::/scripts/construction/param_util.tl"]=function() return {makeTrackTypeDefaultParam=function() return {} end,makeTrackTypeHighSpeedParam=function() return {} end,makeTrackCatenaryParam=function() return {} end} end; _ = function(s) return s end');
run('menu = (function() '+fs.readFileSync(root+'menu.lua','utf8')+' end)()');
run(fs.readFileSync('tests/test-v2.lua','utf8'));

run(fs.readFileSync('tests/test-v3.lua','utf8'));
run(fs.readFileSync(root+'signal_runtime.script.lua','utf8'));
run(fs.readFileSync('tests/test-signal-runtime.lua','utf8'));
run(fs.readFileSync('tests/test-signal-terrain.lua','utf8'));


run('package.preload["cabad_mixed_station::/mixed_station/length_options.lua"]=function() '+fs.readFileSync(root+'length_options.lua','utf8')+' end');
run(fs.readFileSync('tests/test-v4.lua','utf8'));
run(fs.readFileSync(root+'template.script.lua','utf8'));
run(fs.readFileSync('tests/test-composite.lua','utf8'));

run('package.preload["cabad_mixed_station::/mixed_station/menu.lua"]=function() return menu end');
run(fs.readFileSync(root+'mixed_station.con.lua','utf8'));
run('local d=data(); assert(#d.constructionTemplates==1 and d.constructionTemplates[1].type=="DYNAMIC" and d.createTemplateScript.fileName=="template.script@createTemplateFn"); print("Verified legacy single-construction hover/menu descriptor")');
