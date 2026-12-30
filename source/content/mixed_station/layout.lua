local layout = {}
local base = "::/stations/rail/modular_station/"
local categories = { "passenger", "universal", "goods", "bulk", "liquid", "flatbed" }
local lengths = { 2, 3, 4, 6, 8, 10, 12 }
local function era(year)
    return year >= 1990 and "c" or year >= 1950 and "b" or "a"
end
local function count(params, kind)
    return math.max(0, math.min(4, (params["ms_" .. kind] or (kind == "passenger" and 2 or 3)) - 1))
end
function layout.create(params,geometryOnly)
    local columns, terminals = {}, {}
    local cursor = 0
    local function platform(kind)
        local width = kind == "passenger" and 1 or 2
        columns[#columns+1] = { i = cursor, kind = kind, width = width }
        cursor = cursor + width
    end
    local function track(kind)
        columns[#columns+1] = { i = cursor, kind = "track", width = 1, service = kind }
        terminals[#terminals+1] = { i = cursor, kind = kind }
        cursor = cursor + 1
    end
    local function single(kind, leading)
        if leading then platform(kind); track(kind) else track(kind); platform(kind) end
    end
    local function pair(kind)
        track(kind); platform(kind); track(kind)
    end
    local function group(kinds)
        local odd, pairs = {}, {}
        for _, kind in ipairs(kinds) do
            local n = count(params, kind)
            for k = 1, math.floor(n/2) do pairs[#pairs+1] = kind end
            if n%2 == 1 then odd[#odd+1] = kind end
        end
        local canStartPlatform = #columns == 0 or columns[#columns].kind ~= "track"
        -- Keep an exterior platform available for station buildings.
        if canStartPlatform and #odd == 0 and #pairs > 0 then
            local kind = table.remove(pairs, 1)
            odd[#odd+1] = kind; odd[#odd+1] = kind
        end
        if canStartPlatform and #odd > 0 then single(table.remove(odd, 1), true) end
        for _, kind in ipairs(pairs) do pair(kind) end
        for i, kind in ipairs(odd) do single(kind, i%2 == 0) end
    end
    group({"passenger"})
    group({"universal", "goods", "bulk", "liquid", "flatbed"})
    if #terminals == 0 then return nil, "Choose at least one terminal" end
    local modules = {}
    local year = params.year or 1900
    local stationEra = era(year)
    local trackIndex = math.min(params.trackType or 1, year < 1930 and 1 or year < 1980 and 2 or 3)
    local trackNames = { "simple", "standard", "high_speed" }
    local trackName = trackNames[trackIndex]
    local wire = year >= 1921 and params.catenary == 2
    local trackResource = "::/infrastructure/track/" .. trackName .. "/" .. trackName .. (wire and "_catenary" or "") .. ".street_template"
    local moduleTrack = "::/trainstation___/infrastructure/track/" .. trackName .. "/" .. trackName .. (wire and "_catenary" or "") .. ".street_template"
    -- Existing stations keep the previous length index; the new menu adds 80 m at the start.
    local length = lengths[params.ms_platform_length or ((params.ms_length or 3) + 1)]
    if type(params.ms_length_m)=="number" and params.ms_length_m>=40 and params.ms_length_m<=1960 and params.ms_length_m%40==0 then length=params.ms_length_m/40 end
    local first = -math.floor((length-1)/2)
    local last = first + length - 1
    if geometryOnly then
        return {columns=columns,terminals=terminals,first=first,last=last,trackResource=trackResource,wire=wire}
    end
    for _, column in ipairs(columns) do
        for j = first, last do
            local offset = 1000*column.i + 10*j
            if column.kind == "track" then
                modules[8400000+offset] = moduleTrack
            elseif column.kind == "passenger" then
                modules[7400000+offset] = base .. "platform_passenger_era_" .. stationEra .. ".module"
                modules[10400000+offset] = base .. "platform_passenger_roof_era_" .. stationEra .. ".module"
                if j == 0 then modules[10800000+offset] = base .. "addon_platform_passenger_stairs_era_" .. stationEra .. ".module" end
            else
                local suffix = column.kind == "universal" and "" or "_" .. column.kind
                modules[6400000+offset] = base .. "platform_cargo_era_" .. stationEra .. suffix .. ".module"
            end
        end
    end
    local hasPassenger = count(params, "passenger") > 0
    local hasCargo = #terminals > count(params, "passenger")
    if hasPassenger then modules[3400000+(length==1 and hasCargo and -20 or 0)] = base .. "main_building_1_era_" .. stationEra .. ".module" end
    if hasCargo then
        -- Separate access buildings along the same exterior platform.
        modules[3400000 + (hasPassenger and length>1 and 40 or 0)] = base .. "main_building_1_cargo.module"
    end
    return { modules = modules, columns = columns, terminals = terminals, first = first, last = last,
        trackResource = trackResource, wire = wire }
end
return layout



