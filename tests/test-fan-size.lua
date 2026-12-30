local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
for fan=1,3 do for turn=1,2 do
    local function extent(universal)
        local plan=assert(approaches.terrainPlan({year=2020,ms_fan=fan,ms_turn=turn,ms_universal=universal,ms_length_m=240}))
        local result=0
        for _,node in ipairs(plan.list.edges) do result=math.max(result,math.abs(node[1][turn==2 and 1 or 2])) end
        return result
    end
    local none,one,two=extent(1),extent(2),extent(3)
    assert(none<=one and one<=two,"Removing universal terminals lengthened the default fan")
end end
print("Verified default fan extent decreases with fewer universal terminals")

local function speedExtent(flatbed)
    local plan=assert(approaches.terrainPlan({year=2020,ms_fan=1,ms_turn=1,ms_length_m=240,
        ms_universal=5,ms_goods=5,ms_bulk=5,ms_liquid=5,ms_flatbed=flatbed+1,
        ms_lines=1,ms_passenger_lines=1,ms_dedicated=2}))
    local extent=0
    for _,node in ipairs(plan.list.edges) do extent=math.max(extent,math.abs(node[1][2])) end
    return extent
end
assert(speedExtent(3)<=speedExtent(4)+0.001,"Compatible larger fan should be reusable")

-- Reused fans must connect every real platform to an outer snap and leave
-- no loose branches or signals for the omitted terminals.
local function key(p) return string.format("%.3f,%.3f",p[1],p[2]) end
for fan=1,3 do for turn=1,2 do for lanes=1,4 do
    local params={year=2020,ms_fan=fan,ms_turn=turn,ms_length_m=240,
        ms_universal=5,ms_goods=5,ms_bulk=5,ms_liquid=5,ms_flatbed=4,
        ms_lines=lanes,ms_passenger_lines=lanes,ms_dedicated=2,ms_signals=3}
    local plan=assert(approaches.terrainPlan(params))
    local graph,allowed={},{}
    for i=1,#plan.list.edges,2 do
        local a,b=key(plan.list.edges[i][1]),key(plan.list.edges[i+1][1])
        graph[a]=graph[a] or {}; graph[b]=graph[b] or {}
        graph[a][#graph[a]+1]=b; graph[b][#graph[b]+1]=a
    end
    local snaps={}
    for _,index in ipairs(plan.list.snapNodes) do
        local k=key(plan.list.edges[index+1][1])
        assert(#graph[k]==1,"Snap must be a dead end")
        snaps[k]=true; allowed[k]=true
    end
    local reaches={}
    local queue={}
    for k in pairs(snaps) do queue[#queue+1]=k; reaches[k]=true end
    while #queue>0 do
        local k=table.remove(queue)
        for _,other in ipairs(graph[k]) do
            if not reaches[other] then reaches[other]=true; queue[#queue+1]=other end
        end
    end
    for _,sign in ipairs({-1,1}) do for _,p in ipairs(plan.ends[sign]) do
        local k=key({p.x,p.y})
        assert(reaches[k],"Platform cannot reach a mainline")
        allowed[k]=true
    end end
    for k,neighbors in pairs(graph) do
        assert(#neighbors~=1 or allowed[k],"Unused dangling branch")
    end
    for _,s in ipairs(plan.signals) do
        if s.kind=="platform" then
            local found=false
            for _,sign in ipairs({-1,1}) do for _,p in ipairs(plan.ends[sign]) do
                if math.abs(s.position[1]-p.x)<0.01 and math.abs(s.position[2]-p.y-sign*2)<0.01 then found=true end
            end end
            assert(found,"Signal on an omitted platform")
        end
    end
end end end
print("Verified fan reuse connectivity, snap ends and platform signals")
