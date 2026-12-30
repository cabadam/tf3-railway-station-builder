local layout=require "cabad_mixed_station::/mixed_station/layout.lua"
local function v(x,y,z) return {x=x,y=y,z=z} end
package.preload['::/scripts/vec2.tl']=function() return {new=v} end
package.preload['::/scripts/vec3.tl']=function() return {new=v,degToRad=v,add=function(a,b)return v(a.x+b.x,a.y+b.y,(a.z or 0)+(b.z or 0)) end,sub=function(a,b)return v(a.x-b.x,a.y-b.y,(a.z or 0)-(b.z or 0)) end,mul=function(a,b)return v(a.x*b,a.y*b,(a.z or 0)*b) end} end
package.preload['::/scripts/mat4.tl']=function() return {rotZYXTransl=function(_,p)return p end,rotZTransl=function(_,p)return p end,transl=function(p)return p end} end
package.preload['::/stations/rail/trainstationutil.lua']=function() return {stationYMin=-10,stationYMax=10} end
for _,name in ipairs({'::/scripts/construction/constructionutil.lua','::/scripts/construction/collider_util_serialized.tl','::/scripts/construction/modulesutil.lua','::/scripts/construction/laneutil.lua','::/scripts/table_util.tl'}) do package.preload[name]=function()return {} end end

ug_require=require

