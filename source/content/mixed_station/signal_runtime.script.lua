local approaches = require "cabad_mixed_station::/mixed_station/approaches.lua"
local subscribed=false
local function message(s) log.message("Mixed Station Builder: "..s) end
local function worldSignals(params,transform)
    local model="::/infrastructure/signal/signal_path_"..((params.year or 1900)<1950 and "a" or "c")..".con"
    local result={}
    for _,signal in ipairs(approaches.signalPlan(params)) do
        local p,h=signal.position,signal.heading
        local at=transform:transformPosition(api.type.Vec3f.new(p[1],p[2],p[3]))
        local ahead=transform:transformPosition(api.type.Vec3f.new(p[1]+h[1],p[2]+h[2],p[3]+h[3]))
        result[#result+1]={position={at.x,at.y,at.z},heading={ahead.x-at.x,ahead.y-at.y,ahead.z-at.z},oneWay=signal.oneWay,model=model}
    end
    return result
end
local function sample(edge,t)
    local a,b,c,d=edge.position0,edge.tangent0,edge.position1,edge.tangent1
    local t2,t3=t*t,t*t*t
    local u,v,w,z=2*t3-3*t2+1,t3-2*t2+t,-2*t3+3*t2,t3-t2
    return a.x*u+b.x*v+c.x*w+d.x*z,a.y*u+b.y*v+c.y*w+d.y*z,a.z*u+b.z*v+c.z*w+d.z*z
end
local function locate(signal,player)
    local p,h=signal.position,signal.heading
    local nearby=api.engine.util.octree.findEntitiesInCircle(api.type.Vec2f.new(p[1],p[2]),180,api.type.ComponentType.BASE_EDGE)
    local best,bestDistance=nil,1.5
    for _,entity in ipairs(nearby or {}) do
        local comp=api.engine.getComponent(entity,api.type.ComponentType.BASE_EDGE)
        local owned=api.engine.getComponent(entity,api.type.ComponentType.PLAYER_OWNED)
        if comp and comp.roadType==api.type.enum.RoadType.TRACK and owned and owned.player==player then
            local owner=api.engine.system.streetConnectorSystem.getConstructionEntityForEdge(entity)
            if not owner or owner<0 or not api.engine.entityExists(owner) then
                local a,b=comp.position0,comp.position1
                local nearbyChord=p[1]>=math.min(a.x,b.x)-5 and p[1]<=math.max(a.x,b.x)+5
                    and p[2]>=math.min(a.y,b.y)-5 and p[2]<=math.max(a.y,b.y)+5
                local dx,dy=b.x-a.x,b.y-a.y
                local count=math.max(20,math.ceil(math.sqrt(dx*dx+dy*dy)*2))
                for i=1,nearbyChord and count-1 or 0 do
                    local t=i/count
                    local x,y,z=sample(comp,t)
                    local distance=math.sqrt((x-p[1])^2+(y-p[2])^2+(z-p[3])^2)
                    if distance<bestDistance then
                        local nx,ny=sample(comp,math.min(1,t+1/count))
                        local vx,vy=nx-x,ny-y
                        local dot=vx*h[1]+vy*h[2]
                        local length=math.sqrt((vx*vx+vy*vy)*(h[1]*h[1]+h[2]*h[2]))
                        if length>0 and math.abs(dot)/length>0.95 then
                            bestDistance=distance
                            best={entity=entity,param=t,left=dot<0,signal=signal}
                        end
                    end
                end
            end
        end
    end
    return best
end
local function alreadySignaled(comp,at)
    for _,object in ipairs(comp.objects or {}) do
        if object[2]==api.type.enum.EdgeObjectType.SIGNAL then
            local existing=api.engine.getComponent(object[1],api.type.ComponentType.EDGE_OBJECT)
            if not existing or math.abs(existing.param-at)<0.03 then return true end
        end
    end
    return false
end
local function place(located,player)
    local byEdge,order={},{}
    for _,signal in ipairs(located) do
        if not byEdge[signal.entity] then
            byEdge[signal.entity]={}
            order[#order+1]=signal.entity
        end
        byEdge[signal.entity][#byEdge[signal.entity]+1]=signal
    end
    local proposal=api.type.SimpleProposal.new()
    local adds,removes,objects={}, {}, {}
    local placeholder=-1000000
    for _,entity in ipairs(order) do
        local comp=api.engine.getComponent(entity,api.type.ComponentType.BASE_EDGE)
        local owned=api.engine.getComponent(entity,api.type.ComponentType.PLAYER_OWNED)
        if comp and owned and owned.player==player then
            local segment=api.type.SegmentAndEntity.new()
            segment.entity=-#adds-1
            segment.type=1
            segment.comp=comp
            segment.playerOwned=owned
            local edgeObjects={}
            for _,existing in ipairs(comp.objects or {}) do edgeObjects[#edgeObjects+1]={existing[1],existing[2]} end
            local changed=false
            for _,target in ipairs(byEdge[entity]) do
                if not alreadySignaled(comp,target.param) then
                    local object=api.type.SimpleStreetProposal.EdgeObject.new()
                    object.edgeEntity=segment.entity
                    object.param=target.param
                    object.left=target.left
                    object.oneWay=target.signal.oneWay
                    object.model=target.signal.model
                    object.playerEntity=player
                    objects[#objects+1]=object
                    edgeObjects[#edgeObjects+1]={placeholder,api.type.enum.EdgeObjectType.SIGNAL}
                    placeholder=placeholder-1
                    changed=true
                end
            end
            if changed then
                segment.comp.objects=edgeObjects
                adds[#adds+1]=segment
                removes[#removes+1]=entity
            end
        end
    end
    if #objects==0 then return end
    proposal.streetProposal.edgesToAdd=adds
    proposal.streetProposal.edgesToRemove=removes
    proposal.streetProposal.edgeObjectsToAdd=objects
    local context=api.type.Context.new()
    context.player=player
    api.cmd.sendCommand(api.cmd.makeWorldBuildProposalCmd(proposal,context,false,true),function(_,success)
        message(success and ("Placed "..#objects.." path signals") or "Game refused automatic path signals; the station remains built")
    end)
end
function data()
    return {
        update=function(_,state)
            if not subscribed then
                state:subscribeToNoEvents()
                state:subscribeToEvent("builder.proposalApply")
                subscribed=true
            end
        end,
        guiHandleEvent=function(_,_,guiState,_,_,name,param)
            if name~="builder.proposalApply" then return end
            local ok,err=pcall(function()
                local proposal=param and param[1]
                if not proposal or not proposal.toAdd then return end
                local state=guiState:get() or {}
                state.jobs=state.jobs or {}
                local approachPresent=false
                for _,con in ipairs(proposal.toAdd) do
                    if type(con.fileName)=="string" and con.fileName:find("mixed_station/approach_tracks.con",1,true) then approachPresent=true end
                end
                local rebuilding=type(proposal.old2new)=="table" and next(proposal.old2new)~=nil
                for _,con in ipairs(proposal.toAdd) do
                    local name=type(con.fileName)=="string" and con.fileName or ""
                    local isApproach=name:find("mixed_station/approach_tracks.con",1,true)
                    local isStation=name:find("mixed_station/mixed_station.con",1,true)
                    local params=con.construction and con.construction.params
                    -- Station module edits must not recreate approach signals the player has customized.
                    local queue=isApproach or (isStation and not approachPresent and not rebuilding)
                    if queue and params and (params.ms_signals or 1)>1 then
                        local signals=worldSignals(params,con.transf)
                        if #signals>0 then state.jobs[#state.jobs+1]={signals=signals,tries=0,ready=0} end
                    end
                end
                guiState:set(state)
            end)
            if not ok then message("Could not queue signals: "..tostring(err)) end
        end,
        guiUpdate=function(_,_,guiState)
            local state=guiState:get()
            if not state or not state.jobs or #state.jobs==0 then return end
            local pending={}
            local player=api.engine.util.getPlayer()
            for _,job in ipairs(state.jobs) do
                job.tries=job.tries+1
                local ok,err=pcall(function()
                    local found={}
                    for _,signal in ipairs(job.signals) do
                        local target=locate(signal,player)
                        if target then found[#found+1]=target end
                    end
                    if #found==#job.signals then job.ready=job.ready+1 else job.ready=0 end
                    if job.ready>=3 then
                        place(found,player)
                    elseif job.tries>=180 then
                        -- Don't place a partial set of one-way signals: a service could become unreachable.
                        message("Could not locate every signal track after construction; no automatic signals added")
                    else
                        pending[#pending+1]=job
                    end
                end)
                if not ok then message("Signal placement failed: "..tostring(err)) end
            end
            state.jobs=pending
            guiState:set(state)
        end,
    }
end



