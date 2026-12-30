local approaches=require "cabad_mixed_station::/mixed_station/approaches.lua"
local keys={"ms_universal","ms_goods","ms_bulk","ms_liquid","ms_flatbed"}
local failures,cases=0,0
local function extent(counts,fan,turn)
    local params={year=2020,ms_fan=fan,ms_turn=turn,ms_length_m=240}
    for i,key in ipairs(keys) do params[key]=counts[i]+1 end
    local plan=approaches.terrainPlan(params)
    if not plan then return nil end
    local result=0
    for _,node in ipairs(plan.list.edges) do
        result=math.max(result,math.abs(node[1][turn==2 and 1 or 2]))
    end
    return result
end
-- Vary each cargo category from 0 to 4 while the others take 0, 2 or 4.
for fan=1,3 do for turn=1,2 do for changed=1,5 do
    for mask=0,80 do
        local counts,n={},mask
        for i=1,5 do
            if i==changed then counts[i]=0 else counts[i]=(n%3)*2; n=math.floor(n/3) end
        end
        local previous=extent(counts,fan,turn)
        for value=1,4 do
            counts[changed]=value
            local current=extent(counts,fan,turn)
            if previous and current then
                cases=cases+1
                if current+0.001<previous then
                    failures=failures+1
                    if failures<=8 then
                        print("Shorter after adding terminal",fan,turn,keys[changed],table.concat(counts,","),previous,current)
                    end
                end
            end
            previous=current
        end
    end
end end end
print("Fan monotonicity comparisons",cases,"violations",failures)
assert(failures==0,"Fan length is not monotonic for all tested cargo combinations")
