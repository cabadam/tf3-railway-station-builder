local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
local terrain={}
local function key(p) return string.format("%.3f,%.3f",p[1],p[2]) end
local function distance(a,b) return math.sqrt((b[1]-a[1])^2+(b[2]-a[2])^2) end
local function world(transform,p)
    local v=transform:transformPosition(api.type.Vec3f.new(p[1],p[2],p[3]))
    return {v.x,v.y,v.z}
end
local function sample(a,b,ta,tb,t)
    local t2,t3=t*t,t*t*t
    local p,d={},{}
    for i=1,3 do
        p[i]=(2*t3-3*t2+1)*a[i]+(t3-2*t2+t)*ta[i]+(-2*t3+3*t2)*b[i]+(t3-t2)*tb[i]
        d[i]=(6*t2-6*t)*a[i]+(3*t2-4*t+1)*ta[i]+(-6*t2+6*t)*b[i]+(3*t2-2*t)*tb[i]
    end
    return p,d
end
function terrain.prepare(params,transform)
    local plan=approaches.terrainPlan(params)
    if not plan then return end
    local graph={nodes={},edges={},resource=plan.list.params.type}
    local anchors,ids={},{}
    for _,ends in pairs(plan.ends) do
        for _,endpoint in ipairs(ends) do anchors[key({endpoint.x,endpoint.y})]=true end
    end
    local function node(p)
        local id=key(p)
        if not ids[id] then
            ids[id]=#graph.nodes+1
            graph.nodes[ids[id]]={position=world(transform,p),anchor=anchors[id] and true or false}
        end
        return ids[id]
    end
    local origin=world(transform,{0,0,0})
    local function motion(tangent,scale)
        local v=world(transform,tangent)
        return {(v[1]-origin[1])*scale,(v[2]-origin[2])*scale,0}
    end
    for i=1,#plan.list.edges,2 do
        local a,ta=plan.list.edges[i][1],plan.list.edges[i][2]
        local b,tb=plan.list.edges[i+1][1],plan.list.edges[i+1][2]
        -- Sample hills between the station and the outer ends, including on long straights.
        local count=math.max(1,math.ceil(distance(a,b)/20))
        for j=0,count-1 do
            local p,dp=sample(a,b,ta,tb,j/count)
            local q,dq=sample(a,b,ta,tb,(j+1)/count)
            graph.edges[#graph.edges+1]={a=node(p),b=node(q),ta=motion(dp,1/count),tb=motion(dq,1/count)}
        end
    end
    return graph
end
-- Grade-constrained ground profile. Fixed station ends are level anchors.
-- Propagate their height bounds, then lower peaks until adjacent nodes meet the grade limit.
function terrain.profile(graph,anchors,heightAt,template)
    local build,curve,shape=template and template.maxSlopeBuild,template and template.maxSlope,template and template.maxSlopeShape
    if type(build)~="number" or type(curve)~="number" or build<=0 or curve<=0 then
        return nil,"Track template has no usable slope limits"
    end
    -- Level end tangents produce a cubic with a peak grade 1.5 times
    -- its chord grade. Respect both the build and resulting-curve limits.
    local maxChordGrade=math.min(build,curve/1.5)
    if type(shape)=="number" and shape>0 then maxChordGrade=math.min(maxChordGrade,shape/1.5) end
    local lo,hi,z={},{},{}
    for i,node in ipairs(graph.nodes) do
        local anchor=anchors[i]
        if anchor then lo[i]=anchor.position[3]; hi[i]=lo[i]
        else lo[i]=-math.huge; hi[i]=math.huge end
        z[i]=heightAt(node.position[1],node.position[2]) or node.position[3]
    end
    local function limit(e) return maxChordGrade*distance(graph.nodes[e.a].position,graph.nodes[e.b].position) end
    for _=1,#graph.nodes do
        local changed=false
        for _,e in ipairs(graph.edges) do
            local a,b,d=e.a,e.b,limit(e)
            local na,nb=math.max(lo[a],lo[b]-d),math.max(lo[b],lo[a]-d)
            local xa,xb=math.min(hi[a],hi[b]+d),math.min(hi[b],hi[a]+d)
            if na~=lo[a] or nb~=lo[b] or xa~=hi[a] or xb~=hi[b] then changed=true end
            lo[a],lo[b],hi[a],hi[b]=na,nb,xa,xb
        end
        if not changed then break end
    end
    for i=1,#graph.nodes do
        if lo[i]>hi[i]+0.001 then return nil,"Station end elevations are inconsistent" end
        z[i]=math.max(lo[i],math.min(hi[i],z[i]))
    end
    for _=1,#graph.nodes do
        local changed=false
        for _,e in ipairs(graph.edges) do
            local a,b,d=e.a,e.b,limit(e)
            if z[a]>z[b]+d+0.00001 then z[a]=z[b]+d; changed=true end
            if z[b]>z[a]+d+0.00001 then z[b]=z[a]+d; changed=true end
        end
        if not changed then break end
    end
    return z
end
function terrain.findAnchors(graph)
    local found={}
    for i,node in ipairs(graph.nodes) do
        if node.anchor then
            local p=node.position
            local ids=api.engine.util.octree.findEntitiesInCircle(api.type.Vec2f.new(p[1],p[2]),3,api.type.ComponentType.BASE_NODE)
            local nearest,best=1.0,nil
            for _,id in ipairs(ids or {}) do
                local comp=api.engine.getComponent(id,api.type.ComponentType.BASE_NODE)
                local connector=api.engine.system.streetConnectorSystem
                local tracks=api.engine.system.streetSystem.getNodeTrackSegments(id) or {}
                local owner=connector.getConstructionEntityForNode(id)
                if (not owner or owner<0) and #tracks==1 then
                    owner=connector.getConstructionEntityForEdge(tracks[1])
                end
                if comp and owner and owner>=0 and api.engine.entityExists(owner) then
                    local construction=api.engine.getComponent(owner,api.type.ComponentType.CONSTRUCTION)
                    local name=construction and construction.fileName or ""
                    if type(name)=="string" and name:find("mixed_station/mixed_station.con",1,true) and #tracks==1 then
                        local q={comp.position.x,comp.position.y,comp.position.z}
                        local d=distance(p,q)
                        if d<nearest and math.abs(p[3]-q[3])<3 then nearest=d; best={id=id,position=q} end
                    end
                end
            end
            if not best then return nil end
            found[i]=best
        end
    end
    return found
end
function terrain.build(graph,anchors,player)
    local templateId=api.res.streetTemplateRep.find(graph.resource)
    if templateId<0 then return nil,"Could not find approach track template" end
    local template=api.res.streetTemplateRep.get(templateId)
    local ground={}
    local heights,err=terrain.profile(graph,anchors,function(x,y)
        local height=api.engine.terrain.getHeightAt(api.type.Vec2f.new(x,y))
        ground[key({x,y})]=height
        return height
    end,template)
    if not heights then return nil,err end
    local maxGap=0
    for i,node in ipairs(graph.nodes) do
        local height=ground[key(node.position)]
        if height then maxGap=math.max(maxGap,math.abs(height-heights[i])) end
    end
    local proposal=api.type.SimpleProposal.new()
    local nodes,edges,ids,positions={},{},{},{}
    local function vec(p) return api.type.Vec3f.new(p[1],p[2],p[3]) end
    for i,node in ipairs(graph.nodes) do
        local anchor=anchors[i]
        if anchor then ids[i]=anchor.id; positions[i]=anchor.position
        else
            positions[i]={node.position[1],node.position[2],heights[i]}
            local entry=api.type.NodeAndEntity.new()
            entry.entity=-#nodes-1
            entry.comp.position=vec(positions[i])
            ids[i]=entry.entity
            nodes[#nodes+1]=entry
        end
    end
    for i,e in ipairs(graph.edges) do
        local segment=api.type.SegmentAndEntity.new()
        segment.entity=-#nodes-i
        segment.type=1
        segment.comp.node0=ids[e.a]; segment.comp.node1=ids[e.b]
        segment.comp.position0=vec(positions[e.a]); segment.comp.position1=vec(positions[e.b])
        segment.comp.tangent0=vec(e.ta); segment.comp.tangent1=vec(e.tb)
        segment.comp.type=api.type.enum.BaseEdgeType.NORMAL; segment.comp.typeIndex=-1
        segment.comp.roadType=api.type.enum.RoadType.TRACK
        segment.comp.laneConfigs=template.laneConfigs
        segment.comp.roadTemplate=graph.resource; segment.comp.roadStyle=template.streetStyle
        edges[#edges+1]=segment
    end
    proposal.streetProposal.nodesToAdd=nodes
    proposal.streetProposal.edgesToAdd=edges
    local context=api.type.Context.new()
    context.player=player
    context.checkTerrainAlignment=true
    context.cleanupStreetGraph=true
    return {proposal=proposal,context=context,positions=positions,maxGroundGap=maxGap}
end
function terrain.adjustSignalHeights(graph,positions,signals)
    for _,signal in ipairs(signals) do
        local p=signal.position
        local best=math.huge
        for _,edge in ipairs(graph.edges) do
            local a,b=positions[edge.a],positions[edge.b]
            local dx,dy=b[1]-a[1],b[2]-a[2]
            local d2=dx*dx+dy*dy
            if d2>0 then
                local t=math.max(0,math.min(1,((p[1]-a[1])*dx+(p[2]-a[2])*dy)/d2))
                local d=distance(p,{a[1]+t*dx,a[2]+t*dy})
                if d<best then
                    best=d
                    p[3]=a[3]+(b[3]-a[3])*(3*t*t-2*t*t*t)
                end
            end
        end
    end
end
return terrain
