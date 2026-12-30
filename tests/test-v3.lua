local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
local layout=require "cabad_mixed_station::/mixed_station/layout.lua"
local function planFor(params)
    local plan=layout.create(params)
    local ends={[-1]={},[1]={}}
    for _,terminal in ipairs(plan.terminals) do
        for _,sign in ipairs({-1,1}) do
            local y=(sign==-1 and plan.first or plan.last)*40+sign*20
            ends[sign][#ends[sign]+1]={x=terminal.i*5,y=y,passenger=terminal.kind=="passenger"}
        end
    end
    return approaches.build(params,plan,ends),plan
end
local function key(p) return string.format("%.3f,%.3f",p[1],p[2]) end
local function lengthOfList(list)
    local total=0
    for i=1,#list.edges,2 do
        local a,b=list.edges[i][1],list.edges[i+1][1]
        total=total+math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)
    end
    return total
end
local cases=0
for turn=1,2 do for lines=1,4 do for passenger=1,4 do for fan=1,2 do for mode=1,4 do for direction=1,2 do
    local params={year=2020,trackType=2,ms_turn=turn,ms_fan=fan,ms_lines=lines,ms_passenger_lines=passenger,ms_signals=mode,ms_signal_direction=direction,ms_dedicated=2,ms_universal=1,ms_platform_length=5}
    local list,plan=planFor(params)
    local signals=approaches.signalPlan(params)
    local mainline=mode==2 or mode==3
    local exit=mode==3 or mode==4
    local platformCount,oneWayPlatforms=0,0
    for _,terminal in ipairs(plan.terminals) do
        local tracks=terminal.kind=="passenger" and passenger or lines
        if direction==2 and tracks==1 then
            platformCount=platformCount+1; oneWayPlatforms=oneWayPlatforms+1
        else platformCount=platformCount+2 end
    end
    assert(#signals==(mainline and (direction==2 and lines+passenger or 2*(lines+passenger)) or 0)+(exit and platformCount or 0))
    assert(#list.snapNodes==2*(lines+passenger))
    assert((list.freeNodes~=nil)==(#signals>0))
    if list.freeNodes then assert(#list.freeNodes==#list.edges) end
    local degree={}
    for i=1,#list.edges,2 do
        for j=i,i+1 do local k=key(list.edges[j][1]); degree[k]=(degree[k] or 0)+1; assert(degree[k]<=3) end
    end
    for _,index in ipairs(list.snapNodes) do
        local p=list.edges[index+1][1]
        assert(degree[key(p)]==1,"Snap node must have exactly one incident track")
    end
    local entries,outgoing,platform,platformOneWay=0,0,0,0
    for _,s in ipairs(signals) do
        if s.kind=="entry" then entries=entries+1; assert(s.oneWay==(direction==2))
        elseif s.kind=="departure" then outgoing=outgoing+1; assert(s.oneWay and direction==2)
        else platform=platform+1; if s.oneWay then platformOneWay=platformOneWay+1 end end
        -- Each proposed signal lies strictly on a straight edge and faces along the track.
        local found=false
        for j=1,#list.edges,2 do
            local a,b=list.edges[j][1],list.edges[j+1][1]
            local dx,dy=b[1]-a[1],b[2]-a[2]
            local length2=dx*dx+dy*dy
            local t=((s.position[1]-a[1])*dx+(s.position[2]-a[2])*dy)/length2
            if t>0 and t<1 then
                local px,py=a[1]+t*dx,a[2]+t*dy
                local tangent=list.edges[j][2]
                if math.abs(px-s.position[1])+math.abs(py-s.position[2])<0.001 and math.abs(dx-tangent[1])+math.abs(dy-tangent[2])<0.001 then found=true; break end
            end
        end
        assert(found,"Signal not on a straight segment: "..s.kind)
    end
    assert(outgoing==0)
    if mainline then assert(entries==(direction==2 and lines+passenger or 2*(lines+passenger))) end
    if exit then assert(platform==platformCount and platformOneWay==oneWayPlatforms) end
    cases=cases+1
end end end end end end
for shape=1,2 do
    local a=planFor({year=2020,ms_turn=shape,ms_fan=1,ms_universal=1,ms_lines=2,ms_dedicated=2})
    local b=planFor({year=2020,ms_turn=shape,ms_fan=2,ms_universal=1,ms_lines=2,ms_dedicated=2})
    assert(lengthOfList(b)<lengthOfList(a),"Compact geometry is not shorter")
end
print("Verified "..cases.." signal/geometry variants, one-way direction balance, signal positions and switch degrees")
