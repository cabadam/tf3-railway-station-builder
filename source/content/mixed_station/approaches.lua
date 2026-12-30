local approaches = {}
local layout = require "cabad_mixed_station::/mixed_station/layout.lua"
local function point(x, y) return {x,y,0} end
local function edge(list,a,b,ta,tb)
    local function magnitude(p) return math.sqrt(p[1]^2+p[2]^2) end
    local size=math.max(magnitude({b[1]-a[1],b[2]-a[2]}),magnitude(ta),magnitude(tb))
    local count=math.max(1,math.ceil(size/120))
    local function sample(t)
        local t2,t3=t*t,t*t*t
        local p,d={},{}
        for k=1,3 do
            p[k]=(2*t3-3*t2+1)*a[k]+(t3-2*t2+t)*ta[k]+(-2*t3+3*t2)*b[k]+(t3-t2)*tb[k]
            d[k]=((6*t2-6*t)*a[k]+(3*t2-4*t+1)*ta[k]+(-6*t2+6*t)*b[k]+(3*t2-2*t)*tb[k])/count
        end
        return p,d
    end
    for i=0,count-1 do
        local p,dp=sample(i/count)
        local q,dq=sample((i+1)/count)
        list.edges[#list.edges+1]={p,dp}
        list.edges[#list.edges+1]={q,dq}
    end
    return #list.edges-1
end
local function straight(list,a,b)
    local dx,dy = b[1]-a[1],b[2]-a[2]
    local length = math.sqrt(dx*dx+dy*dy)
    if length < 0.01 then return end
    return edge(list,a,b,point(dx,dy),point(dx,dy))
end
local function newList(resource)
    return {type="TRACK",params={type=resource},edges={},snapNodes={},tag2nodes={},alignTerrain=true}
end
local function settings(params)
    local balanced=params.ms_fan==2
    local compact=params.ms_fan==3
    return {compact=compact,balanced=balanced, radius=compact and 58 or balanced and 60 or 80, convergingRadius=compact and 58 or balanced and 70 or 85,
        minRun=compact and 25 or balanced and 30 or 50, switchGap=compact and 16 or balanced and 20 or 30,
        bendRadius=compact and (params.trackType==3 and 60 or 58) or balanced and (params.trackType==3 and 80 or 65) or (params.trackType==3 and 120 or 85)}
end
local function runFor(style,shift,minimum)
    return math.max(minimum or style.minRun,math.sqrt(6*style.radius*shift))
end
local function connectFan(list,coordinates,wanted,world,along,style,extraSide)
    if #coordinates==0 then return end
    table.sort(coordinates)
    local depth=0
    local partitions={}
    local number=math.min(wanted,#coordinates)
    for i=1,number do
        local group={}
        for j=math.floor((i-1)*#coordinates/number)+1,math.floor(i*#coordinates/number) do
            group[#group+1]=coordinates[j]
        end
        partitions[i]=group
    end
    -- Merge adjacent tracks in stages, preserving the order of the groups.
    while true do
        local widest,done=0,true
        for _,group in ipairs(partitions) do
            if #group>1 then done=false end
            for i=1,#group-1,2 do widest=math.max(widest,group[i+1]-group[i]) end
        end
        if done then break end
        local run=runFor(style,widest*((style.compact or style.balanced) and 0.5 or 1))
        for index,group in ipairs(partitions) do
            local nextGroup={}
            for i=1,#group,2 do
                local target=group[i+1] and (group[i]+group[i+1])/2 or group[i]
                for j=i,math.min(i+1,#group) do
                    edge(list,world(group[j],depth),world(target,depth+run),along(run),along(run))
                end
                nextGroup[#nextGroup+1]=target
            end
            partitions[index]=nextGroup
        end
        depth=depth+run
    end
    local roots={}
    for _,group in ipairs(partitions) do roots[#roots+1]=group[1] end
    -- Expand to more line tracks than there are station tracks using binary switches.
    if wanted>#roots then
        local min,max=roots[1],roots[#roots]
        local spacing=math.max(5,(max-min)/math.max(1,wanted-1))
        local middle=(min+max)/2
        if extraSide==-1 then middle=max-(wanted-1)*spacing/2 end
        if extraSide==1 then middle=min+(wanted-1)*spacing/2 end
        local branches={}
        for i,root in ipairs(roots) do
            branches[i]={x=root,first=math.floor((i-1)*wanted/#roots)+1,last=math.floor(i*wanted/#roots)}
        end
        local function target(first,last)
            return middle+((first+last)/2-(wanted+1)/2)*spacing
        end
        while true do
            local done=true
            for _,branch in ipairs(branches) do if branch.first~=branch.last then done=false end end
            if done then break end
            local run=runFor(style,spacing*wanted)
            local nextBranches={}
            for _,branch in ipairs(branches) do
                local mid=math.floor((branch.first+branch.last)/2)
                local function add(first,last)
                    local x=target(first,last)
                    edge(list,world(branch.x,depth),world(x,depth+run),along(run),along(run))
                    nextBranches[#nextBranches+1]={x=x,first=first,last=last}
                end
                add(branch.first,mid)
                if mid<branch.last then add(mid+1,branch.last) end
            end
            branches=nextBranches
            depth=depth+run
        end
        roots={}
        for _,branch in ipairs(branches) do roots[#roots+1]=branch.x end
    end
    return {roots=roots,depth=depth}
end
-- A converging fan shifts the whole group towards its final mainline while the binary branches merge.
-- Unlike serial fan stages plus an outer S-bend, all lateral motion shares the same longitudinal distance.
local function convergingFans(list,services,world,style)
    local partitions={}
    local low,high=math.huge,-math.huge
    for _,service in ipairs(services) do
        table.sort(service.coordinates)
        if #service.coordinates<service.wanted then return nil end
        low=math.min(low,service.coordinates[1]); high=math.max(high,service.coordinates[#service.coordinates])
        service.partitions={}
        for i=1,service.wanted do
            local nodes={}
            for j=math.floor((i-1)*#service.coordinates/service.wanted)+1,math.floor(i*#service.coordinates/service.wanted) do
                nodes[#nodes+1]={mean=service.coordinates[j],weight=1,t=0}
            end
            local p={nodes=nodes,service=service,first=nodes[1].mean}
            partitions[#partitions+1]=p; service.partitions[#service.partitions+1]=p
        end
    end
    table.sort(partitions,function(a,b)return a.first<b.first end)
    local middle=(low+high)/2
    local segments,maxStages={},1
    local function shrink(t) return 1-3*t*t+2*t*t*t end
    local function slope(t) return -6*t+6*t*t end
    for index,p in ipairs(partitions) do
        p.target=middle+(index-(#partitions+1)/2)*5
        local levels=math.max(1,math.ceil(math.log(#p.nodes)/math.log(2)))
        maxStages=math.max(maxStages,levels)
        local nodes=p.nodes
        for stage=1,levels do
            local nextNodes={}
            for i=1,#nodes,2 do
                local a,b=nodes[i],nodes[i+1]
                local weight=a.weight+(b and b.weight or 0)
                local mean=(a.mean*a.weight+(b and b.mean*b.weight or 0))/weight
                local n={mean=mean,weight=weight,t=stage/levels}
                for _,previous in ipairs(b and {a,b} or {a}) do
                    local dt=n.t-previous.t
                    segments[#segments+1]={t0=previous.t,t1=n.t,
                        x0=p.target+shrink(previous.t)*(previous.mean-p.target),
                        x1=p.target+shrink(n.t)*(n.mean-p.target),
                        dx0=slope(previous.t)*(previous.mean-p.target)*dt,
                        dx1=slope(n.t)*(n.mean-p.target)*dt}
                end
                nextNodes[#nextNodes+1]=n
            end
            nodes=nextNodes
        end
    end
    local length=math.max(maxStages*24,math.sqrt(6*style.convergingRadius*(high-low)/2))
    -- Fit the continuous cubic curves to the chosen radius using their actual curvature.
    for _=1,20 do
        local peak=0
        for _,e in ipairs(segments) do
            local dy=length*(e.t1-e.t0)
            for i=0,12 do
                local t=i/12
                local dx=(6*t*t-6*t)*e.x0+(3*t*t-4*t+1)*e.dx0+(-6*t*t+6*t)*e.x1+(3*t*t-2*t)*e.dx1
                local ddx=(12*t-6)*e.x0+(6*t-4)*e.dx0+(-12*t+6)*e.x1+(6*t-2)*e.dx1
                local curvature=math.abs(ddx*dy)/(dx*dx+dy*dy)^1.5
                peak=math.max(peak,curvature)
            end
        end
        if peak*style.convergingRadius<=1 then break end
        length=length*math.max(1.02,math.sqrt(peak*style.convergingRadius)*1.01)
    end
    local origin=world(0,0)
    local function direction(dx,dy)
        local p=world(dx,dy)
        return point(p[1]-origin[1],p[2]-origin[2])
    end
    for _,e in ipairs(segments) do
        local dy=length*(e.t1-e.t0)
        edge(list,world(e.x0,e.t0*length),world(e.x1,e.t1*length),direction(e.dx0,dy),direction(e.dx1,dy))
    end
    local groups={}
    for _,service in ipairs(services) do
        local roots={}
        for _,p in ipairs(service.partitions) do roots[#roots+1]=p.target end
        table.sort(roots)
        groups[#groups+1]={roots=roots,depth=length}
    end
    return groups
end
local function signal(signals,position,heading,oneWay,kind)
    signals[#signals+1]={position=position,heading=heading,oneWay=oneWay,kind=kind}
end
local function finish(list,groups,world,along,style,params,sign,curved,platformLength,signals)
    local depth=0
    local roots={}
    for _,group in ipairs(groups) do depth=math.max(depth,group.depth) end
    for _,group in ipairs(groups) do
        group.lines={}
        for _,root in ipairs(group.roots) do
            straight(list,world(root,group.depth),world(root,depth))
            local line={source=root}
            roots[#roots+1]=line
            group.lines[#group.lines+1]=line
        end
    end
    table.sort(roots,function(a,b) return a.source<b.source end)
    local middle=(roots[1].source+roots[#roots].source)/2
    local shift=0
    for i,line in ipairs(roots) do
        line.x=middle+(i-(#roots+1)/2)*5
        shift=math.max(shift,math.abs(line.source-line.x))
    end
    local run=shift>0.01 and runFor(style,shift,style.minRun-5) or 0
    if run>0 then
        for _,line in ipairs(roots) do
            edge(list,world(line.source,depth),world(line.x,depth+run),along(run),along(run))
        end
        depth=depth+run
    end
    -- Both crossover directions are provided, but each switch is on a different node.
    -- Compress the mainline spacing first, so crossover length depends on track spacing, not station width.
    local stages=0
    for _,group in ipairs(groups) do
        group.crosses={}
        for i=1,#group.lines-1 do group.crosses[#group.crosses+1]={i,i+1} end
        for i=#group.lines-1,1,-1 do group.crosses[#group.crosses+1]={i+1,i} end
        stages=math.max(stages,#group.crosses)
    end
    if stages>0 then
        local crossoverRun=runFor(style,5)
        for stage=1,stages do
            local nextDepth=depth+style.switchGap
            for _,line in ipairs(roots) do
                straight(list,world(line.x,depth),world(line.x,nextDepth))
                straight(list,world(line.x,nextDepth),world(line.x,nextDepth+crossoverRun))
            end
            for _,group in ipairs(groups) do
                local cross=group.crosses[stage]
                if cross then
                    local a,b=group.lines[cross[1]].x,group.lines[cross[2]].x
                    edge(list,world(a,nextDepth),world(b,nextDepth+crossoverRun),along(crossoverRun),along(crossoverRun))
                end
            end
            depth=nextDepth+crossoverRun
        end
    end
    local mode=params.ms_signals or 1
    local mainlineSignals=mode==2 or mode==3
    local oneWay=params.ms_signal_direction~=1
    for _,group in ipairs(groups) do
        local count=#group.lines
        for i,line in ipairs(group.lines) do
            local rank=curved and count-i+1 or i
            local outgoing=(rank>math.floor(count/2))==(sign==1)
            if params.ms_signal_side==2 then outgoing=not outgoing end
            -- An inbound signal needs a short straight before the first switch.
            -- Snap nodes must be dead ends, never the switch at the fan boundary.
            -- A short outbound stub gives the game a unique edge to snap.
            if oneWay and outgoing then
                local endpoint=straight(list,world(line.x,depth),world(line.x,depth+5))
                list.snapNodes[#list.snapNodes+1]=endpoint
            else
                local endpoint=straight(list,world(line.x,depth),world(line.x,depth+12))
                list.snapNodes[#list.snapNodes+1]=endpoint
                if mainlineSignals then
                    signal(signals,world(line.x,depth+6),along(-1),oneWay,"entry")
                end
            end
        end
    end
end
local function turn(list,x,y,sign,radius)
    local segments=3
    local delta=math.pi/2/segments
    local tangentLength=4*radius*math.tan(delta/4)
    local function pos(angle)
        return point(x+radius*(1-math.cos(angle)),y+sign*radius*math.sin(angle))
    end
    local function tangent(angle)
        return point(tangentLength*math.sin(angle),sign*tangentLength*math.cos(angle))
    end
    for i=0,segments-1 do
        edge(list,pos(i*delta),pos((i+1)*delta),tangent(i*delta),tangent((i+1)*delta))
    end
end
local function buildRaw(params,plan,ends)
    local style=settings(params)
    local list=newList(plan.trackResource)
    local signals={}
    local dedicated=params.ms_dedicated~=1
    local mode=params.ms_signals or 1
    local platformSignals=mode==3 or mode==4
    for _,sign in ipairs({-1,1}) do
        local nodes=ends[sign]
        if #nodes>0 then
            local cargo,passenger={},{}
            local baseY,maxX=0,-math.huge
            for _,node in ipairs(nodes) do
                baseY=math.max(baseY,sign*node.y)
                maxX=math.max(maxX,node.x)
            end
            -- Keep a short, constant lead before the first switch for platform exit signals.
            baseY=baseY+12
            local curved=params.ms_turn==2
            local bendX=maxX+style.bendRadius
            local function world(lat,depth)
                if curved then return point(bendX+depth,sign*(baseY+lat)) end
                return point(lat,sign*(baseY+depth))
            end
            local function along(length)
                if curved then return point(length,0) end
                return point(0,sign*length)
            end
            for _,node in ipairs(nodes) do
                straight(list,point(node.x,node.y),point(node.x,sign*baseY))
                local oneWay=params.ms_signal_direction~=1
                local serviceTracks=dedicated and node.passenger and (params.ms_passenger_lines or 1) or (params.ms_lines or 1)
                -- Multiple mainlines can carry departures at both ends. Keep platform
                -- signals two-way so trains can enter from either end of the platform.
                local bidirectional=not oneWay or serviceTracks>1
                local outgoing=(sign==1)
                if params.ms_signal_side==2 then outgoing=not outgoing end
                if platformSignals and (bidirectional or outgoing) then
                    signal(signals,point(node.x,node.y+sign*2),point(0,sign),not bidirectional,"platform")
                end
                local lateral=node.x
                if curved then
                    local radius=bendX-node.x
                    turn(list,node.x,sign*baseY,sign,radius)
                    lateral=radius
                end
                local group=dedicated and node.passenger and passenger or cargo
                group[#group+1]=lateral
            end
            local passengerSide
            if #cargo>0 and #passenger>0 then passengerSide=passenger[1]<cargo[1] and -1 or 1 end
            local cargoCount=math.max(1,math.min(4,params.ms_lines or 1))
            local passengerCount=math.max(1,math.min(4,params.ms_passenger_lines or 1))
            -- Use the same fan planner as terminal counts change. Switching
            -- algorithms at a terminal-count threshold can lengthen smaller stations.
            local services={}
            if #cargo>0 then services[#services+1]={coordinates=cargo,wanted=cargoCount} end
            if #passenger>0 then services[#services+1]={coordinates=passenger,wanted=passengerCount} end
            local groups=convergingFans(list,services,world,style)
            if not groups then
                groups={}
                local cargoFan=connectFan(list,cargo,cargoCount,world,along,style,passengerSide and -passengerSide)
                local passengerFan=connectFan(list,passenger,passengerCount,world,along,style,passengerSide)
                if cargoFan then groups[#groups+1]=cargoFan end
                if passengerFan then groups[#groups+1]=passengerFan end
            end
            finish(list,groups,world,along,style,params,sign,curved,(plan.last-plan.first+1)*40,signals)
        end
    end
    if #signals>0 then
        -- Native one-way signals are edge objects on editable track. Keep the approach tracks editable when signaling.
        list.freeNodes={}
        for i=1,#list.edges do list.freeNodes[i]=i-1 end
    end
    return list,signals
end
local function planEnds(plan)
    local ends={[-1]={},[1]={}}
    for _,terminal in ipairs(plan.terminals) do
        for _,sign in ipairs({-1,1}) do
            local y=(sign==-1 and plan.first or plan.last)*40+sign*20
            ends[sign][#ends[sign]+1]={x=terminal.i*5,y=y,passenger=terminal.kind=="passenger"}
        end
    end
    return ends
end
local function pointKey(p)
    return string.format("%.3f,%.3f",p[1],p[2])
end
local function endKey(p)
    return pointKey({p.x,p.y})..(p.passenger and ":p" or ":c")
end
local function matchingEnds(actual,expected)
    local keys={}
    for _,sign in ipairs({-1,1}) do
        for _,p in ipairs(expected[sign]) do keys[endKey(p)]=true end
        for _,p in ipairs(actual[sign]) do
            if not keys[endKey(p)] then return nil end
            keys[endKey(p)]=nil
        end
    end
    return keys
end
-- Remove each unused platform's branch back to its first junction.
local function pruneFan(list,signals,extraEnds)
    local adjacent,removed={},{}
    for i=1,#list.edges,2 do
        local a,b=pointKey(list.edges[i][1]),pointKey(list.edges[i+1][1])
        adjacent[a]=adjacent[a] or {}; adjacent[b]=adjacent[b] or {}
        adjacent[a][#adjacent[a]+1]={edge=i,other=b}
        adjacent[b][#adjacent[b]+1]={edge=i,other=a}
    end
    local function live(key)
        local result={}
        for _,e in ipairs(adjacent[key] or {}) do
            if not removed[e.edge] then result[#result+1]=e end
        end
        return result
    end
    local omitSignals={}
    for _,p in ipairs(extraEnds) do
        local key=pointKey({p.x,p.y})
        if #live(key)~=1 then return end
        while true do
            local edges=live(key)
            if #edges~=1 then return end
            removed[edges[1].edge]=true
            key=edges[1].other
            local degree=#live(key)
            if degree>=2 then break end
            if degree==0 then return end
        end
        omitSignals[pointKey({p.x,p.y+(p.y<0 and -2 or 2)})]=true
    end
    local edges,indices={},{}
    for i=1,#list.edges,2 do
        if not removed[i] then
            for j=i,i+1 do
                edges[#edges+1]=list.edges[j]
                indices[pointKey(list.edges[j][1])]=#edges-1
            end
        end
    end
    local snaps={}
    for _,index in ipairs(list.snapNodes) do
        local key=pointKey(list.edges[index+1][1])
        if not indices[key] then return end
        snaps[#snaps+1]=indices[key]
    end
    local kept={}
    for _,s in ipairs(signals) do
        if s.kind~="platform" or not omitSignals[pointKey(s.position)] then kept[#kept+1]=s end
    end
    list.edges=edges; list.snapNodes=snaps
    if list.freeNodes then
        list.freeNodes={}
        for i=1,#edges do list.freeNodes[i]=i-1 end
    end
    return list,kept
end
function approaches.build(params,plan,ends)
    local best,signals=buildRaw(params,plan,ends)
    if not matchingEnds(ends,planEnds(plan)) or not matchingEnds(planEnds(plan),ends) then return best,signals end
    local function extent(list)
        local maximum=0
        local axis=params.ms_turn==2 and 1 or 2
        for _,node in ipairs(list.edges) do maximum=math.max(maximum,math.abs(node[1][axis])) end
        return maximum
    end
    local bestLength=extent(best)
    -- Try a single extra terminal in each existing cargo category. Only reuse
    -- layouts whose retained track ends exactly match the actual station.
    for _,key in ipairs({"ms_universal","ms_goods","ms_bulk","ms_liquid","ms_flatbed"}) do
        local count=params[key] or (key=="ms_universal" and 3 or 3)
        if count>=1 and count<5 then
            local virtualParams={}
            for k,v in pairs(params) do virtualParams[k]=v end
            virtualParams[key]=count+1
            local virtual=layout.create(virtualParams,true)
            if virtual then
                local virtualEnds=planEnds(virtual)
                local missing=matchingEnds(ends,virtualEnds)
                if missing then
                    local extra={}
                    for _,sign in ipairs({-1,1}) do
                        for _,p in ipairs(virtualEnds[sign]) do
                            if missing[endKey(p)] then extra[#extra+1]=p end
                        end
                    end
                    if #extra==2 then
                        local candidate,cs=buildRaw(virtualParams,virtual,virtualEnds)
                        candidate,cs=pruneFan(candidate,cs,extra)
                        if candidate and extent(candidate)<bestLength-0.01 then
                            best,signals,bestLength=candidate,cs,extent(candidate)
                        end
                    end
                end
            end
        end
    end
    return best,signals
end
function approaches.terrainPlan(params)
    local plan=layout.create(params)
    if not plan then return end
    local ends=planEnds(plan)
    local list,signals=approaches.build(params,plan,ends)
    return {list=list,signals=signals,ends=ends}
end
function approaches.signalPlan(params)
    local plan=layout.create(params)
    if not plan then return {} end
    local _,signals=approaches.build(params,plan,planEnds(plan))
    return signals
end
function approaches.buildSeparate(params,plan)
    local ends=planEnds(plan)
    local list=approaches.build(params,plan,ends)
    list.freeNodes={}
    for i=1,#list.edges do list.freeNodes[i]=i-1 end
    -- Both the station-facing ends and the mainline ends are normal snap points.
    for _,sign in ipairs({-1,1}) do
        for _,terminal in ipairs(ends[sign]) do
            for i,node in ipairs(list.edges) do
                if math.abs(node[1][1]-terminal.x)<0.01 and math.abs(node[1][2]-terminal.y)<0.01 then
                    list.snapNodes[#list.snapNodes+1]=i-1; break
                end
            end
        end
    end
    return list
end
function approaches.add(result,params)
    if params.ms_follow_terrain==2 then return end
    local plan=layout.create(params)
    if not plan then return end
    local ends={[-1]={},[1]={}}
    for _,list in ipairs(result.edgeLists) do
        local keep={}
        for _,index in ipairs(list.snapNodes or {}) do
            local node=list.edges[index+1]
            if list.type=="TRACK" and node and math.abs(node[2][2])>0.01 then
                local p,t=node[1],node[2]
                local sign=t[2]>0 and 1 or -1
                local i=math.floor(p[1]/5+0.5)
                local j=math.floor((p[2]-sign*20)/40+0.5)
                local left,right=result.GetModuleAt(i-1,j),result.GetModuleAt(i+1,j)
                local passenger=(left and left.metadata.passenger_platform) or (right and right.metadata.passenger_platform)
                ends[sign][#ends[sign]+1]={x=p[1],y=p[2],passenger=passenger and true or false}
            else
                keep[#keep+1]=index
            end
        end
        list.snapNodes=keep
    end
    local list=approaches.build(params,plan,ends)
    if params.ms_length_m then
        list.freeNodes={}
        for i=1,#list.edges do list.freeNodes[i]=i-1 end
    end
    if #list.edges>0 then
        result.edgeLists[#result.edgeLists+1]=list
        result.edgeListHasCatenary[#result.edgeLists]=plan.wire
    end
end
return approaches
