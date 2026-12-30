local layout=require "cabad_mixed_station::/mixed_station/layout.lua"
local params={year=2020,ms_universal=3,ms_length_m=240,ms_fan=3,ms_signals=3}
local result=data().createCompositeFn({},params)
assert(#result.constructions==2)
local station,track=result.constructions[1],result.constructions[2]
assert(station.constructionFileName:find('mixed_station.con',1,true))
assert(station.params.ms_separate_approaches and not track.params.ms_separate_approaches)
assert(track.constructionFileName:find('approach_tracks.con',1,true))
local result2=data().updateApproachFn({},track.params)
assert(#result2.edgeLists==1 and #result2.edgeLists[1].freeNodes==#result2.edgeLists[1].edges)
local expected=layout.create(params)
assert(#result2.edgeLists[1].snapNodes==2*(#expected.terminals+2))
print('Verified distinct station and editable approach constructions in a single template')
