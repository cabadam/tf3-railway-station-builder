local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
local terrain=require "cabad_mixed_station::/mixed_station/terrain_approaches.lua"
local limits={maxSlopeBuild=0.085,maxSlope=0.13,maxSlopeShape=0.16}
do
    local graph={nodes={{position={0,0,0}},{position={20,0,0}},{position={40,0,0}}},
        edges={{a=1,b=2},{a=2,b=3}}}
    local z=assert(terrain.profile(graph,{[1]={position={0,0,0}}},function(x)return x*0.03 end,limits))
    assert(math.abs(z[3]-1.2)<0.001,"A 3% hillside should be followed")
    local steep=assert(terrain.profile(graph,{[1]={position={0,0,0}}},function(x)return x*0.2 end,limits))
    assert(math.abs(steep[3]-3.4)<0.001,"Grade must respect the selected template")
    local slow=assert(terrain.profile(graph,{[1]={position={0,0,0}}},function(x)return x*0.2 end,{maxSlopeBuild=0.02,maxSlope=0.03}))
    assert(math.abs(slow[3]-0.8)<0.001,"Different templates must produce different limits")
    assert(not terrain.profile(graph,{},function()return 0 end,{}))
end
local function vec(x,y,z) return {x=x,y=y,z=z} end
api={type={Vec3f={new=vec}}}
local transform={transformPosition=function(_,p) return vec(100-p.y,200+p.x,p.z+10) end}
local function geometry(list)
    local out={}
    for _,e in ipairs(list.edges) do
        out[#out+1]=string.format("%.3f,%.3f,%.3f/%.3f,%.3f,%.3f",e[1][1],e[1][2],e[1][3],e[2][1],e[2][2],e[2][3])
    end
    return table.concat(out,";")
end
for turn=1,2 do for fan=1,3 do for runout=1,2 do
    local params={year=2020,ms_turn=turn,ms_fan=fan,ms_runout=runout,ms_lines=2,ms_passenger_lines=2,ms_dedicated=2,ms_universal=1,ms_length_m=240}
    for direction=1,2 do
      local reference
      for mode=1,4 do
        params.ms_signals=mode; params.ms_signal_direction=direction
        local plan=assert(approaches.terrainPlan(params))
        local shape=geometry(plan.list)
        if reference then assert(reference==shape,"Signals changed the approach footprint") else reference=shape end
      end
    end
    local graph=assert(terrain.prepare(params,transform))
    local anchors,count={},0
    for i,n in ipairs(graph.nodes) do
        if n.anchor then anchors[i]={id=1000+i,position=n.position}; count=count+1 end
    end
    assert(count>0)
    local heights=assert(terrain.profile(graph,anchors,function(x,y) return 10+0.3*math.sin(x/20)*y end,limits))
    for i,a in pairs(anchors) do assert(math.abs(heights[i]-a.position[3])<0.001) end
    for _,e in ipairs(graph.edges) do
        local a,b=graph.nodes[e.a].position,graph.nodes[e.b].position
        local d=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
        assert(math.abs(heights[e.a]-heights[e.b])<=0.08501*d,"Grade exceeded")
    end
    local function node() return {comp={}} end
    api.type.NodeAndEntity={new=node}; api.type.SegmentAndEntity={new=node}
    api.type.SimpleProposal={new=function()return {streetProposal={}} end}
    api.type.Context={new=function()return {} end}
    api.type.enum={BaseEdgeType={NORMAL=0},RoadType={TRACK=1}}
    api.type.Vec2f={new=vec}
    api.engine={terrain={getHeightAt=function(p)return 10+p.x/30 end}}
    api.res={streetTemplateRep={find=function()return 1 end,get=function()return {streetStyle="style",laneConfigs={},maxSlopeBuild=0.085,maxSlope=0.13,maxSlopeShape=0.16} end}}
    local result=assert(terrain.build(graph,anchors,1))
    assert(#result.proposal.streetProposal.edgesToAdd==#graph.edges)
    local used={}
    for _,n in ipairs(result.proposal.streetProposal.nodesToAdd) do assert(not used[n.entity]);used[n.entity]=true end
    for _,e in ipairs(result.proposal.streetProposal.edgesToAdd) do
        assert(not used[e.entity]);used[e.entity]=true
        assert(e.comp.roadTemplate==graph.resource and e.comp.laneConfigs)
    end
end end end
print("Verified signal-independent geometry and terrain profiles/proposals for 12 layouts")

-- Exercise the post-placement path with station-owned track endpoints.
local params={year=2020,ms_turn=2,ms_fan=2,ms_lines=1,ms_passenger_lines=1,ms_dedicated=2,ms_universal=1,ms_signals=1,ms_follow_terrain=2}
local graph=assert(terrain.prepare(params,transform))
local stationNodes={}
for i,n in ipairs(graph.nodes) do
    if n.anchor then stationNodes[1000+i]=vec(n.position[1],n.position[2],n.position[3]) end
end
api.type.ComponentType={BASE_NODE="node",CONSTRUCTION="construction"}
api.engine.util={getPlayer=function()return 1 end,octree={findEntitiesInCircle=function(p,r)
    local found={}
    for id,v in pairs(stationNodes) do if (v.x-p.x)^2+(v.y-p.y)^2<=r*r then found[#found+1]=id end end
    return found
end}}
api.engine.system={streetConnectorSystem={getConstructionEntityForNode=function()return 999 end},
    streetSystem={getNodeTrackSegments=function(id)return {id+5000} end}}
api.engine.entityExists=function()return true end
api.engine.getComponent=function(id,kind)
    if kind=="node" then return {position=stationNodes[id]} end
    if kind=="construction" then return {fileName="cabad_mixed_station::/mixed_station/mixed_station.con"} end
end
local sent
api.cmd={makeWorldBuildProposalCmd=function(p)return p end,sendCommand=function(p,cb)sent=p;cb(nil,true) end}
log={message=function()end}
local state={get=function(self)return self.value end,set=function(self,v)self.value=v end}
local runtime=data()
runtime.guiHandleEvent(nil,nil,state,nil,nil,"builder.proposalApply",{{toAdd={{fileName="cabad_mixed_station::/mixed_station/mixed_station.con",construction={params=params},transf=transform}}}})
assert(state.value and #state.value.jobs==1)
for i=1,3 do runtime.guiUpdate(nil,nil,state) end
assert(sent and #sent.streetProposal.edgesToAdd==#graph.edges and #state.value.jobs==0)
print("Verified terrain approach post-placement event and station anchor matching")
