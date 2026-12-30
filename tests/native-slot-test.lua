local layout=require "cabad_mixed_station::/mixed_station/layout.lua"
local native=data()
for n=0,4 do for _,m in ipairs({40,240,840,1960}) do
    local params={ms_universal=n+1,year=2020,ms_length_m=m,modules={}}
    local plan=layout.create(params)
    for id,name in pairs(plan.modules) do
        local md={}
        if name:find('trainstation___') then md.track=true
        elseif name:find('main_building') then md.span={1,2}
        elseif name:find('platform_cargo') then md.platform=true;md.cargo_platform=true
        elseif name:find('platform_passenger_era_') then md.platform=true;md.passenger_platform=true end
        params.modules[id]={name=name,metadata=md}
    end
    local result=native.updateFn({},params)
    local ids,dupes={},{}
    for _,s in ipairs(result.slots) do if ids[s.id] then dupes[#dupes+1]=s.id end;ids[s.id]=true end
    local missing={};for id in pairs(params.modules) do if not ids[id] then missing[#missing+1]=id end end
    assert(#dupes==0 and #missing==0,'slot collision or missing module for universal '..n..' length '..m..' '..tostring(dupes[1])..' '..tostring(missing[1]))
end end
print("Verified native slot generation for 20 wide/long station configurations")
