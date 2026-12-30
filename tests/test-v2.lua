local resources = require "cabad_mixed_station::/mixed_station/resources.lua"
local layout = require "cabad_mixed_station::/mixed_station/layout.lua"
local result = { models = {{ id = "/stations/rail/era_c/perron_5.mdl" }, { id = "other::/asset.mdl" }},
    groundFaces = {{modes={{key="cabad_mixed_station::/terrain/materials/asphalt_01/asphalt_01.gtex"}}}},
    cargoStation = {models={{id="cabad_mixed_station::/stations/rail/cargo/station_1_main.mdl"}}},
    subconstructions = {{groundFaces={{modes={{key="/infrastructure/street/shared/street_border.gtex"}}}}}} }
resources.normalize(result)
resources.normalize(result)
assert(result.models[1].id=="::/stations/rail/era_c/perron_5.mdl")
assert(result.models[2].id=="other::/asset.mdl")
assert(result.groundFaces[1].modes[1].key=="::/terrain/materials/asphalt_01/asphalt_01.gtex")
assert(result.cargoStation.models[1].id=="::/stations/rail/cargo/station_1_main.mdl")
assert(result.subconstructions[1].groundFaces[1].modes[1].key=="::/infrastructure/street/shared/street_border.gtex")
local choices = {80,120,160,240,320,400,480}
for i,length in ipairs(choices) do
    local plan=layout.create({ ms_platform_length=i }); assert((plan.last-plan.first+1)*40==length)
    if i>1 then local old=layout.create({ms_length=i-1}); assert(old.first==plan.first and old.last==plan.last) end
end
local menu = menu().params
for _,param in ipairs(menu) do
    if param.key=="ms_length_m" then
        assert(param.uiType=="ComboBox"); assert(#param.values==12)
        for i=1,12 do assert(param.values[i]==tostring(i*40).." m" and param.numbers[i]==i*40) end
    elseif param.key=="ms_lines" or param.key=="ms_passenger_lines" then
        assert(param.uiType=="ComboBox" and #param.values==4)
        assert(param.values[1]=="1 track" and param.values[4]=="4 tracks")
    end
end
print("Verified resource namespaces, all 7 menu lengths, legacy length indices, and track-count dropdown labels")

