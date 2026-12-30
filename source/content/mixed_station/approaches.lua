local approaches = {}
local layout = require "cabad_mixed_station::/mixed_station/layout.lua"
local function point(x, y) return {x,y,0} end
local function edge(list,a,b,ta,tb)
    list.edges[#list.edges+1] = {a,ta}
    list.edges[#list.edges+1] = {b,tb}
    return #list.edges-1
end
local function straight(list,a,b)
    local dx,dy = b[1]-a[1],b[2]-a[2]
    local length = math.sqrt(dx*dx+dy*dy)
    if length < 0.01 then return end
    return edge(list,a,b,point(dx,dy),point(dx,dy))
end
local function tail(list,world,x,depth,length)
    local count=math.ceil(length/120)
    local endpoint
    for i=1,count do
        endpoint=straight(list,world(x,depth+(i-1)*length/count),world(x,depth+i*length/count))
    end
    return endpoint
end
local function newList(resource)
    return {type="TRACK",params={type=resource},edges={},snapNodes={},tag2nodes={},alignTerrain=true}
end
local function settings(params)
    local compact = params.ms_fan == 2
    return {compact=compact, radius=compact and 60 or 80, minRun=compact and 30 or 50,
        switchGap=compact and 20 or 30, bendRadius=compact and (params.trackType==3 and 80 or 65) or (params.trackType==3 and 120 or 85)}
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
        local run=runFor(style,widest*(style.compact and 0.5 or 1))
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
    local length=mainlineSignals and oneWay and math.max(35,platformLength+20) or 35
    if mainlineSignals then
        for _,group in ipairs(groups) do
            local count=#group.lines
            for i,line in ipairs(group.lines) do
                local rank=curved and count-i+1 or i
                local outgoing=(rank>math.floor(count/2))==(sign==1)
                if params.ms_signal_side==2 then outgoing=not outgoing end
                if oneWay and outgoing then
                    -- A train waiting here can clear every preceding switch completely.
                    signal(signals,world(line.x,depth+platformLength+10),along(1),true,"departure")
                else
                    signal(signals,world(line.x,depth+10),along(-1),oneWay,"entry")
                end
            end
        end
    end
    for _,line in ipairs(roots) do
        local endpoint=tail(list,world,line.x,depth,length)
        list.snapNodes[#list.snapNodes+1]=endpoint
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
function approaches.build(params,plan,ends)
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
            if platformSignals then baseY=baseY+25 end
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
                if platformSignals then
                    -- Two-way path signal facing out of the platform, before any turn or switch.
                    signal(signals,point(node.x,node.y+sign*8),point(0,sign),false,"platform")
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
            local groups={}
            local cargoFan=connectFan(list,cargo,math.max(1,math.min(4,params.ms_lines or 1)),world,along,style,passengerSide and -passengerSide)
            local passengerFan=connectFan(list,passenger,math.max(1,math.min(4,params.ms_passenger_lines or 1)),world,along,style,passengerSide)
            if cargoFan then groups[#groups+1]=cargoFan end
            if passengerFan then groups[#groups+1]=passengerFan end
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
function approaches.signalPlan(params)
    local plan=layout.create(params)
    if not plan then return {} end
    local ends={[-1]={},[1]={}}
    for _,terminal in ipairs(plan.terminals) do
        for _,sign in ipairs({-1,1}) do
            local y=(sign==-1 and plan.first or plan.last)*40+sign*20
            ends[sign][#ends[sign]+1]={x=terminal.i*5,y=y,passenger=terminal.kind=="passenger"}
        end
    end
    local _,signals=approaches.build(params,plan,ends)
    return signals
end
function approaches.add(result,params)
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
    if #list.edges>0 then
        result.edgeLists[#result.edgeLists+1]=list
        result.edgeListHasCatenary[#result.edgeLists]=plan.wire
    end
end
return approaches


