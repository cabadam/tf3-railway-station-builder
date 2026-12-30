local layout=require "cabad_mixed_station::/mixed_station/layout.lua"
local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
local params={year=2020,ms_universal=3,ms_length_m=240,ms_fan=3,ms_signals=1}
local expected=layout.create(params)
local result=data().createTemplateFn({},params)
assert(result.constructions==nil)
for id,name in pairs(expected.modules) do assert(result[id]==name) end
local native={type="TRACK",edges={},snapNodes={}}
local cells={}
for _,col in ipairs(expected.columns) do for i=0,col.width-1 do cells[col.i+i]=col.kind end end
for _,terminal in ipairs(expected.terminals) do
    for _,sign in ipairs({-1,1}) do
        local y=(sign==-1 and expected.first or expected.last)*40+sign*20
        native.edges[#native.edges+1]={{terminal.i*5,y,0},{0,sign*2,0}}
        native.snapNodes[#native.snapNodes+1]=#native.edges-1
    end
end
local station={edgeLists={native},edgeListHasCatenary={true},GetModuleAt=function(i)
    local kind=cells[i]
    if kind then return {metadata={passenger_platform=kind=="passenger",track=kind=="track"}} end
end}
approaches.add(station,params)
local tracks=station.edgeLists[2]
assert(tracks and #tracks.freeNodes==#tracks.edges and #tracks.snapNodes==4)
print('Verified native station template and editable approach tracks with signals disabled')
