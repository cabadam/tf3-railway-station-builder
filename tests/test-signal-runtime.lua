local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
local params={year=2020,ms_signals=3,ms_signal_direction=2,ms_signal_side=1,ms_turn=2,ms_lines=2,ms_passenger_lines=2,ms_fan=2,ms_dedicated=2,ms_universal=1}
local expected=approaches.signalPlan(params)
local entities,edges={},{}
local function vec(x,y,z) return {x=x,y=y,z=z} end
for i,s in ipairs(expected) do
    entities[i]=i
    local p,h=s.position,s.heading
    edges[i]={node0=i,position0=vec(p[1]-10*h[1],p[2]-10*h[2],4),position1=vec(p[1]+10*h[1],p[2]+10*h[2],4),tangent0=vec(20*h[1],20*h[2],0),tangent1=vec(20*h[1],20*h[2],0),objects={},roadType=0}
end
local sent
log={message=function() end}
api={type={ComponentType={BASE_EDGE="base",PLAYER_OWNED="owner",EDGE_OBJECT="object"},enum={RoadType={TRACK=1},EdgeObjectType={SIGNAL=2}},Vec2f={new=vec},Vec3f={new=vec},SegmentAndEntity={new=function() return {} end},SimpleProposal={new=function() return {streetProposal={}} end},SimpleStreetProposal={EdgeObject={new=function() return {} end}},Context={new=function() return {} end}},
    engine={util={getPlayer=function() return 1 end,octree={findEntitiesInCircle=function() return entities end}},getComponent=function(entity,kind) if kind=="base" then return edges[entity] end end,entityExists=function() return false end,system={streetSystem={getNodeTrackSegments=function(node) return {node} end},streetConnectorSystem={getConstructionEntityForEdge=function() return -1 end}}},
    cmd={makeWorldBuildProposalCmd=function(proposal) return proposal end,sendCommand=function(proposal,callback) sent=proposal; callback(nil,true) end}}
local state={value=nil,get=function(self)return self.value end,set=function(self,v)self.value=v end}
local transform={transformPosition=function(_,p)return p end}
local runtime=data()
runtime.guiHandleEvent(nil,nil,state,nil,nil,"builder.proposalApply",{{toAdd={{fileName="cabad_mixed_station::/mixed_station/mixed_station.con",construction={params=params},transf=transform}}}})
assert(state.value and #state.value.jobs==1)
for i=1,3 do runtime.guiUpdate(nil,nil,state) end
assert(sent and #sent.streetProposal.edgeObjectsToAdd==#expected)
local placeholders={}
for _,segment in ipairs(sent.streetProposal.edgesToAdd) do
    for _,object in ipairs(segment.comp.objects) do
        if object[1]<0 then
            assert(object[1]<=-400000000,"Invalid edge-object placeholder range")
            placeholders[object[1]]=true
        end
    end
end
local placeholderCount=0
for _ in pairs(placeholders) do placeholderCount=placeholderCount+1 end
assert(placeholderCount==#expected)
local oneWay=0
for _,object in ipairs(sent.streetProposal.edgeObjectsToAdd) do
    assert(object.model=="::/infrastructure/signal/signal_path_c.con")
    if object.oneWay then oneWay=oneWay+1 end
end
assert(oneWay==4)
assert(#state.value.jobs==0)
print("Verified signal event queue, native command payload, and one-way flags with a mocked TF3 API")
