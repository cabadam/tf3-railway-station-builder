local layout = require "cabad_mixed_station::/mixed_station/layout.lua"
local approaches = require "cabad_mixed_station::/mixed_station/approaches.lua"
local categories = {"passenger","universal","goods","bulk","liquid","flatbed"}
local n = 0
for a=0,4 do for b=0,4 do for c=0,4 do for d=0,4 do for e=0,4 do for f=0,4 do
    local expected={a,b,c,d,e,f}
    local params={year=2020,trackType=3,catenary=2}
    local total=0
    for i,kind in ipairs(categories) do params["ms_"..kind]=expected[i]+1; total=total+expected[i] end
    local plan=layout.create(params)
    if total==0 then assert(not plan) else
        assert(#plan.terminals==total)
        local cells={}
        for _,col in ipairs(plan.columns) do for i=0,col.width-1 do assert(not cells[col.i+i]); cells[col.i+i]=col.kind end end
        local actual={}
        for _,col in ipairs(plan.columns) do
            if col.kind=="track" then
                for _,neighbor in ipairs({col.i-1,col.i+1}) do
                    local kind=cells[neighbor]
                    if kind and kind~="track" then actual[kind]=(actual[kind] or 0)+1 end
                end
            end
        end
        for i,kind in ipairs(categories) do assert((actual[kind] or 0)==expected[i],kind.." expected "..expected[i].." got "..(actual[kind] or 0)) end
        assert(cells[0]~="track")
        assert(plan.columns[#plan.columns].i<=65)
    end
    n=n+1
end end end end end end
print("Verified exact platform-side counts across "..n.." configurations")
local function check(params)
    local plan = assert(layout.create(params))
    local cells = {}
    local native = {type="TRACK",edges={},snapNodes={}}
    for _,col in ipairs(plan.columns) do for i=0,col.width-1 do cells[col.i+i]=col.kind end end
    for _,terminal in ipairs(plan.terminals) do
        for _,sign in ipairs({-1,1}) do
            native.edges[#native.edges+1]={{terminal.i*5,sign*120,0},{0,sign*2,0}}
            native.snapNodes[#native.snapNodes+1]=#native.edges-1
        end
    end
    local result={edgeLists={native},edgeListHasCatenary={true},GetModuleAt=function(i,j)
        local kind=cells[i]
        if kind then return { metadata={ passenger_platform=kind=="passenger",cargo_platform=kind~="passenger" and kind~="track", track=kind=="track" }} end
    end}
    approaches.add(result,params)
    assert(#native.snapNodes==0)
    local list=result.edgeLists[2]; assert(list and #list.edges%2==0)
    local want=(params.ms_lines or 1)*2
    if params.ms_dedicated==2 then want=want+(params.ms_passenger_lines or 1)*2 end
    assert(#list.snapNodes==want,"Wrong number of approach endpoints: "..#list.snapNodes.." versus "..want)
    local function key(p)return string.format("%.3f,%.3f",p[1],p[2]) end
    local graph={}
    local degrees={}
    for i=1,#list.edges,2 do
        local a,b=key(list.edges[i][1]),key(list.edges[i+1][1]); assert(a~=b)
        graph[a]=graph[a] or {}; graph[b]=graph[b] or {}; assert(not graph[a][b],"Duplicate track edge"); graph[a][b]=true; graph[b][a]=true
        degrees[a]=(degrees[a] or 0)+1; degrees[b]=(degrees[b] or 0)+1
        assert(degrees[a]<=3 and degrees[b]<=3,"Four-connection switch at "..a.." or "..b)
    end
    local function walk(node,seen)
        if seen[node] then return end; seen[node]=true
        for nextNode in pairs(graph[node] or {}) do walk(nextNode,seen) end
    end
    local exits={}
    for _,index in ipairs(list.snapNodes) do local k=key(list.edges[index+1][1]); assert(not exits[k]); exits[k]=true end
    for _,terminal in ipairs(plan.terminals) do
        for _,sign in ipairs({-1,1}) do
            local seen={}; walk(key({terminal.i*5,sign*120}),seen)
            local connected=0; for k in pairs(exits) do if seen[k] then connected=connected+1 end end
            local expected=params.ms_lines or 1
            if params.ms_dedicated==2 and terminal.kind=="passenger" then expected=params.ms_passenger_lines or 1 end
            assert(connected==expected,"Incorrect graph connectivity: "..connected.." versus "..expected)
        end
    end
end
for turn=1,2 do for lines=1,4 do for paxLines=1,4 do for dedicated=1,2 do for fan=1,2 do
    check({ year=2020, trackType=3, catenary=2,ms_turn=turn,ms_lines=lines,ms_passenger_lines=paxLines,ms_dedicated=dedicated,ms_fan=fan,ms_universal=1 })
end end end end end
print("Verified 128 approach configurations, external snap counts, and service isolation")

