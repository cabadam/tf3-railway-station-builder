local paramUtil = require "::/scripts/construction/param_util.tl"
local function choice(key, name, values, default, group, tooltip)
    return { key = key, name = _(name), values = values, defaultIndex = default,
        group = group, displayMode = "Horizontal", tooltip = tooltip and _(tooltip) }
end
return function()
    local counts = { "0", "1", "2", "3", "4" }
    local function dropdown(key, name, values, default, group, tooltip)
        local param = choice(key, name, values, default, group, tooltip)
        param.uiType = "ComboBox"
        param.displayMode = "Sparse"
        return param
    end
    local params = {
        choice("ms_passenger", "Passenger terminals", counts, 2, "platforms"),
        choice("ms_universal", "Universal cargo terminals", counts, 3, "platforms"),
        choice("ms_goods", "Goods terminals", counts, 3, "platforms"),
        choice("ms_bulk", "Bulk terminals", counts, 3, "platforms"),
        choice("ms_liquid", "Liquid terminals", counts, 3, "platforms"),
        choice("ms_flatbed", "Flatbed terminals", counts, 3, "platforms"),
        dropdown("ms_length_m", "Length", { "40 m", "80 m", "120 m", "160 m", "200 m", "240 m", "280 m", "320 m", "360 m", "400 m", "440 m", "480 m" }, 6, "platforms", "Length of each platform, excluding connecting tracks."),
        dropdown("ms_turn", "Approach shape", { _("Straight"), _("90° turn") }, 1, "approaches", "Curve all platform tracks before the fan or connect directly along the platforms."),
        dropdown("ms_lines", "Mainline tracks", { "1 track", "2 tracks", "3 tracks", "4 tracks" }, 1, "approaches", "Number of shared or cargo rail connections at each end of the station."),
        dropdown("ms_dedicated", "Passenger line", { _("Shared"), _("Dedicated") }, 2, "approaches", "Use the mainline tracks or a physically separate passenger rail connection."),
        dropdown("ms_passenger_lines", "Passenger tracks", { "1 track", "2 tracks", "3 tracks", "4 tracks" }, 1, "approaches", "Number of separate passenger rail connections at each end; applies when Passenger line is Dedicated."),
        { key="ms_follow_terrain",name=_("Follow terrain"),values={_("No"),_("Yes")},defaultIndex=1,group="approaches",uiType="CheckBox",tooltip=_("Build approach tracks after station placement, following the ground within railway slope limits. Only the station is shown in preview.") },
        dropdown("ms_runout", "Mainline extension", { _("Standard (35 m)"), _("Platform length clearance") }, 1, "approaches", "Optional extra clearance beyond the fan for long trains stopped at an outbound signal. Applies regardless of signal placement."),
        dropdown("ms_fan", "Fan geometry", { _("Speed efficient"), _("Balanced"), _("Compact") }, 1, "approaches", "Speed efficient uses gentler curves; Balanced uses shorter runs; Compact uses a converging fan and tighter bends."),
        dropdown("ms_signals", "Signal placement", { _("None"), _("Approaches"), _("Approaches + platform exits"), _("Platform exits only") }, 1, "signals", "Path signals guard the fan from the approaches and optionally the individual platform exits. All approach tracks are editable."),
        dropdown("ms_signal_direction", "Mainline signal type", { _("Two-way"), _("One-way") }, 2, "signals", "One-way enforces travel direction on mainline tracks. Platform exit signals remain two-way."),
        dropdown("ms_signal_side", "Traffic direction", { _("Right-hand / forward"), _("Left-hand / reverse") }, 1, "signals", "For one-way signals, choose the traffic side. With one line track per end, this reverses the through direction of the station."),
        paramUtil.makeTrackTypeDefaultParam(), paramUtil.makeTrackTypeHighSpeedParam(),
        paramUtil.makeTrackCatenaryParam(),
    }
    params[7].numbers = {40,80,120,160,200,240,280,320,360,400,440,480}
    local description = { name = _("Mixed Station Builder"),
        description = _("A configurable mixed freight and passenger station with approach tracks at both ends."),
        icon = "::/stations/rail/modular_station/station_cargo.tga",
        previewIcon = "::/stations/rail/modular_station/station_cargo_preview.tga" }
    local layer = { fileName = "::/gui/construction/construction_desc_layers.script@configureDefaultLayerFn",
        params = { heightmapContours = true } }
    local hud = { fileName = "::/gui/construction/construction_desc_hud_icons.script@configureStationHudIconsFn",
        params = { rail = true, cargo = true } }
    return {
        description = description, availability = { yearFrom = 0, yearTo = 0 }, order = 4900,
        configureLayerScript = layer, configureHudIconsScript = hud, params = params,
        menuCategory = { categories = {{ category = "rail_buildings", order = 4900 }} },
        
    }
end
